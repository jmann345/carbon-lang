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
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.b0f: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.fb7: %Optional.Get.type.b0f = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.410: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.990: %Optional.HasValue.type.410 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.227: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.272: %T.as_type.as.OptionalStorage.impl.Get.type.227 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.7d5: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ce2: %T.as_type.as.OptionalStorage.impl.Has.type.7d5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.4ae: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.537: %T.as_type.as.OptionalStorage.impl.Some.type.4ae = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b3f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.243: %T.as_type.as.OptionalStorage.impl.None.type.b3f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N.fe9) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.064: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.8f8: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.134: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.438: %T.as_type.as.Iterate.impl.Next.type.134 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.a75: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.309: %T.as_type.as.Iterate.impl.NewCursor.type.a75 = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.e28: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.989: type = tuple_type (%impl.elem0.8d9, %impl.elem1.e28) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.d81: <witness> = lookup_impl_witness %tuple.type.989, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.79a: <witness> = lookup_impl_witness %tuple.type.989, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.60a: %Destroy.type = facet_value %tuple.type.989, (%SubobjectDestroy.lookup_impl_witness.d81, %DestroyImpl.lookup_impl_witness.79a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.dd9: <witness> = lookup_impl_witness %impl.elem0.7e9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.ec5: <witness> = lookup_impl_witness %impl.elem0.7e9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.513: <witness> = lookup_impl_witness %impl.elem0.7e9, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.994: %facet_type.130 = facet_value %impl.elem0.7e9, (%SubobjectDestroy.lookup_impl_witness.dd9, %DestroyImpl.lookup_impl_witness.ec5, %Copy.lookup_impl_witness.513) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.ce0: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.21d: %Int.as.Copy.impl.Op.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.31d: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.1, %DestroyImpl.impl_witness.064, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.f64: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.31d> [concrete]
// CHECK:STDOUT:   %pattern_type.fe3: type = pattern_type %Iterate_where.type.f64 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.fe3 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.f64 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.5f0: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.dd9: %pattern_type.5f0 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.fff: %pattern_type.5f0 = wrapper_binding_pattern r, %r.param_patt.dd9 [symbolic]
// CHECK:STDOUT:   %facet_type.15c: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.d4bbe0.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.d68: %facet_type.15c = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.d8e: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.d68) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.a74: %From.as_type.as.ImplicitAs.impl.Convert.type.d8e = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.432: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.2e2: %Int.as.AnyInt.impl.AsInt.type.432 = struct_value () [symbolic]
// CHECK:STDOUT:   %i.patt.dd2: %pattern_type.d94 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.9d0: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.6bf: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.9d0) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.3ea: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.6bf) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.ab1: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.6bf) [symbolic]
// CHECK:STDOUT:   %.0da: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.3ea, %Iterate.facet.6bf [symbolic]
// CHECK:STDOUT:   %impl.elem2.5c4: %.0da = impl_witness_access %Iterate.lookup_impl_witness.9d0, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.3c5: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.9d0, element1 [symbolic]
// CHECK:STDOUT:   %as_type.473: type = facet_access_type %impl.elem1.3c5 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.adf: <specific function> = specific_impl_function %impl.elem2.5c4, @Iterate.WithSelf.NewCursor(%Iterate.facet.6bf) [symbolic]
// CHECK:STDOUT:   %.9f1: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.ab1, %Iterate.facet.6bf [symbolic]
// CHECK:STDOUT:   %impl.elem3.96c: %.9f1 = impl_witness_access %Iterate.lookup_impl_witness.9d0, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.342: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.532: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.468: %Destroy.type = facet_value %DefaultOptionalStorage.342, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.532) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.cff: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.31d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.cc1: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.cff) [concrete]
// CHECK:STDOUT:   %Optional.b97: type = class_type @Optional, @Optional(%OptionalStorage.facet.cc1) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.d23: <specific function> = specific_impl_function %impl.elem3.96c, @Iterate.WithSelf.Next(%Iterate.facet.6bf) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.d7a: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.cc1) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.448: %Optional.HasValue.type.d7a = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.e83: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.cc1) [concrete]
// CHECK:STDOUT:   %Optional.Get.c01: %Optional.Get.type.e83 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.ed6: <specific function> = specific_function %Optional.HasValue.448, @Optional.HasValue(%OptionalStorage.facet.cc1) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.ae6: <specific function> = specific_function %Optional.Get.c01, @Optional.Get(%OptionalStorage.facet.cc1) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.243: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.c862ab.1: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.fe9777.1: %Int.as.AddAssignWith.impl.Op.type.c862ab.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.c862ab.2: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.fe9777.2: %Int.as.AddAssignWith.impl.Op.type.c862ab.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.53e: type = facet_type <@IntFitsIn, @IntFitsIn(%i32) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.633: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i32) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.ecf: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.ed4: %facet_type.53e = facet_value %i32, (%custom_witness.633, %AnyInt.impl_witness.ecf) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.69b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.968, @From.as_type.as.ImplicitAs.impl(%int_32, %facet_value.ed4) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.52e: %ImplicitAs.type.c90 = facet_value %i32, (%ImplicitAs.impl_witness.69b) [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.07a: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.1b1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.b9a: %AddAssignWith.type.243 = facet_value %i32, (%AddAssignWith.impl_witness.07a) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.220: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.b9a) [concrete]
// CHECK:STDOUT:   %.cbb: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.220, %AddAssignWith.facet.b9a [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.013ff3.1: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.653aca.1: %Int.as.AddAssignWith.impl.Op.type.013ff3.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.013ff3.2: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.653aca.2: %Int.as.AddAssignWith.impl.Op.type.013ff3.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.1: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.653aca.2, @Int.as.AddAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.2: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.653aca.1, @Int.as.AddAssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.52e) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc34 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a00: %SubobjectDestroy.type = facet_value %Optional.b97, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.4d3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a00) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c0b: %Destroy.type = facet_value %Optional.b97, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.4d3) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e16: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.38d) [concrete]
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
// CHECK:STDOUT:   %facet_value.b64: %CppRange_where.type.4d3 = facet_value %MutableRange, (%custom_witness.d73, %DestroyImpl.impl_witness.e16, %custom_witness.d60edf.1, %DestroyImpl.impl_witness.064, %Copy.impl_witness.a09, %custom_witness.d73, %DestroyImpl.impl_witness.e16, %custom_witness.b95, %custom_witness.f56, %custom_witness.dbd, %custom_witness.c6a) [concrete]
// CHECK:STDOUT:   %tuple.type.b54: type = tuple_type (%Iterator.c86, %Iterator.c86) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.7bb: %SubobjectDestroy.type = facet_value %tuple.type.b54, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e2e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.7bb) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d17: %Destroy.type = facet_value %tuple.type.b54, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.e2e) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.fee: <witness> = impl_witness imports.%Iterate.impl_witness_table.080, @T.as_type.as.Iterate.impl(%facet_value.b64) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.1d2: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.b64) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.a20: %T.as_type.as.Iterate.impl.NewCursor.type.1d2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.d0c: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.b64) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.61d: %T.as_type.as.Iterate.impl.Next.type.d0c = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.cae: %Iterate_where.type.f64 = facet_value %MutableRange, (%Iterate.impl_witness.fee) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e0c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a26) [concrete]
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
// CHECK:STDOUT:   %facet_value.eab: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.aea, %DestroyImpl.impl_witness.e0c, %custom_witness.d60edf.1, %DestroyImpl.impl_witness.064, %Copy.impl_witness.a09, %custom_witness.aea, %DestroyImpl.impl_witness.e0c, %custom_witness.373, %custom_witness.b7a, %custom_witness.b01, %custom_witness.1cd) [concrete]
// CHECK:STDOUT:   %tuple.type.4be: type = tuple_type (%Iterator.0e9, %Iterator.0e9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.10 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3a4: %SubobjectDestroy.type = facet_value %tuple.type.4be, (%custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5af: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.3a4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.93f: %Destroy.type = facet_value %tuple.type.4be, (%custom_witness.d60edf.11, %DestroyImpl.impl_witness.5af) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.693: <witness> = impl_witness imports.%Iterate.impl_witness_table.080, @T.as_type.as.Iterate.impl(%facet_value.eab) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.c77: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.eab) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.dcf: %T.as_type.as.Iterate.impl.NewCursor.type.c77 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.c9e: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.eab) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.2c1: %T.as_type.as.Iterate.impl.Next.type.c9e = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.8e2: %Iterate_where.type.f64 = facet_value %ConstRange, (%Iterate.impl_witness.693) [concrete]
// CHECK:STDOUT:   %r.param_patt.83e: %pattern_type.0ba = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.c21: %pattern_type.0ba = wrapper_binding_pattern r, %r.param_patt.83e [concrete]
// CHECK:STDOUT:   %Iterate.facet.fbd: %Iterate.type = facet_value %MutableRange, (%Iterate.impl_witness.fee) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.d0e: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.fbd) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.614: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.fbd) [concrete]
// CHECK:STDOUT:   %.f7b: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.d0e, %Iterate.facet.fbd [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.e52: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.a20, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.b64) [concrete]
// CHECK:STDOUT:   %.063: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.614, %Iterate.facet.fbd [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.9db: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.61d, @T.as_type.as.Iterate.impl.Next(%facet_value.b64) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.e00: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.d17) [concrete]
// CHECK:STDOUT:   %Iterate.facet.6c0: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.693) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.424: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.6c0) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.ab6: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.6c0) [concrete]
// CHECK:STDOUT:   %.0a5: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.424, %Iterate.facet.6c0 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.0ba: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.dcf, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.eab) [concrete]
// CHECK:STDOUT:   %.e72: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.ab6, %Iterate.facet.6c0 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.9ad: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.2c1, @T.as_type.as.Iterate.impl.Next(%facet_value.eab) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.100: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.93f) [concrete]
// CHECK:STDOUT:   %complete_type.26d: <witness> = complete_type_witness %tuple.type.b54 [concrete]
// CHECK:STDOUT:   %complete_type.933: <witness> = complete_type_witness %tuple.type.4be [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.35e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b3f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.243)]
// CHECK:STDOUT:   %Core.import_ref.c55: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.4ae) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.537)]
// CHECK:STDOUT:   %Core.import_ref.983: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.7d5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ce2)]
// CHECK:STDOUT:   %Core.import_ref.77c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.227) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.272)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.35e, %Core.import_ref.c55, %Core.import_ref.983, %Core.import_ref.77c, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.ff7: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.ff7), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.20e: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.a75) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.309)]
// CHECK:STDOUT:   %Core.import_ref.c76: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.134) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.438)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.080 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.20e, %Core.import_ref.c76), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.857a: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.ce0) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.21d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.857a), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.03b: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.d8e) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.a74)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.968 = impl_witness_table (%Core.import_ref.03b), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N.fe9)]
// CHECK:STDOUT:   %Core.import_ref.bae: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.432) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.2e2)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.bae), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.29e: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.29e), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.5cc: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.2 (%Int.as.AddAssignWith.impl.Op.type.c862ab.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.2 (constants.%Int.as.AddAssignWith.impl.Op.fe9777.1)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.1b1 = impl_witness_table (%Core.import_ref.5cc), @Int.as.AddAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.Op.33c: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.1 (%Int.as.AddAssignWith.impl.Op.type.c862ab.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.1 (constants.%Int.as.AddAssignWith.impl.Op.fe9777.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc30_17.2: %Iterate_where.type.f64) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc30_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.9d0)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc30_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.6bf)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.3ea)]
// CHECK:STDOUT:   %.loc34_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc34_19.17 (constants.%.0da)]
// CHECK:STDOUT:   %impl.elem2.loc34_19.2: @TestIterate.%.loc34_19.17 (%.0da) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc34_19.2 (constants.%impl.elem2.5c4)]
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3: <specific function> = specific_impl_function %impl.elem2.loc34_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc34_19.3 (constants.%specific_impl_fn.adf)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.ab1)]
// CHECK:STDOUT:   %.loc34_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc34_19.18 (constants.%.9f1)]
// CHECK:STDOUT:   %impl.elem3.loc34_19.2: @TestIterate.%.loc34_19.18 (%.9f1) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc34_19.2 (constants.%impl.elem3.96c)]
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4: <specific function> = specific_impl_function %impl.elem3.loc34_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc34_19.4 (constants.%specific_impl_fn.d23)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc30_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.d94 = value_binding_pattern i [concrete = constants.%i.patt.dd2]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc30_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc34_19.1: @TestIterate.%.loc34_19.17 (%.0da) = impl_witness_access constants.%Iterate.lookup_impl_witness.9d0, element2 [symbolic = %impl.elem2.loc34_19.2 (constants.%impl.elem2.5c4)]
// CHECK:STDOUT:     %bound_method.loc34_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc34_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc34_19.1: <specific function> = specific_impl_function %impl.elem2.loc34_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.6bf) [symbolic = %specific_impl_fn.loc34_19.3 (constants.%specific_impl_fn.adf)]
// CHECK:STDOUT:     %bound_method.loc34_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc34_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.473) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.473) to %var = call %bound_method.loc34_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc34_19.1: @TestIterate.%.loc34_19.18 (%.9f1) = impl_witness_access constants.%Iterate.lookup_impl_witness.9d0, element3 [symbolic = %impl.elem3.loc34_19.2 (constants.%impl.elem3.96c)]
// CHECK:STDOUT:     %bound_method.loc34_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc34_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc34_19.2: <specific function> = specific_impl_function %impl.elem3.loc34_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.6bf) [symbolic = %specific_impl_fn.loc34_19.4 (constants.%specific_impl_fn.d23)]
// CHECK:STDOUT:     %bound_method.loc34_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc34_19.2
// CHECK:STDOUT:     %.loc34_19.1: ref %Optional.b97 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.b97 to %.loc34_19.1 = call %bound_method.loc34_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc34_19.2: ref %Optional.b97 = temporary %.loc34_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc34_19.3: %Optional.HasValue.type.d7a = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.HasValue.448]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.d7a = name_ref HasValue, %.loc34_19.3 [concrete = constants.%Optional.HasValue.448]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc34_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.HasValue.specific_fn.ed6]
// CHECK:STDOUT:     %bound_method.loc34_19.5: <bound method> = bound_method %.loc34_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc34_19.4: %Optional.b97 = acquire_value %.loc34_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc34_19.5(%.loc34_19.4)
// CHECK:STDOUT:     %.loc34_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc34_19.6: bool = converted %Optional.HasValue.call, %.loc34_19.5
// CHECK:STDOUT:     if %.loc34_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc34_19.7: %Optional.Get.type.e83 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.Get.c01]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.e83 = name_ref Get, %.loc34_19.7 [concrete = constants.%Optional.Get.c01]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc34_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.Get.specific_fn.ae6]
// CHECK:STDOUT:     %bound_method.loc34_19.6: <bound method> = bound_method %.loc34_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc34_19.8: %Optional.b97 = acquire_value %.loc34_19.2
// CHECK:STDOUT:     %Optional.Get.call: init %i32 = call %bound_method.loc34_19.6(%.loc34_19.8)
// CHECK:STDOUT:     %.loc34_19.9: %i32 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc34_19.10: %i32 = converted %Optional.Get.call, %.loc34_19.9
// CHECK:STDOUT:     %i32.loc34: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i: %i32 = wrapper_binding i, %.loc34_19.10
// CHECK:STDOUT:     %sum.ref: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %i32 = name_ref i, %i
// CHECK:STDOUT:     %impl.elem0.loc35: %.cbb = impl_witness_access constants.%AddAssignWith.impl_witness.07a, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.2]
// CHECK:STDOUT:     %bound_method.loc35_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc35
// CHECK:STDOUT:     %specific_fn.loc35: <specific function> = specific_function %impl.elem0.loc35, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.1]
// CHECK:STDOUT:     %bound_method.loc35_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc35
// CHECK:STDOUT:     %.loc35: %Int.as.AddAssignWith.impl.Op.type.013ff3.1 = specific_constant imports.%Core.Op.33c, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.1]
// CHECK:STDOUT:     %Op.ref: %Int.as.AddAssignWith.impl.Op.type.013ff3.1 = name_ref Op, %.loc35 [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.1]
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.bound: <bound method> = bound_method %sum.ref, %Op.ref
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.2]
// CHECK:STDOUT:     %bound_method.loc35_9.3: <bound method> = bound_method %sum.ref, %Int.as.AddAssignWith.impl.Op.specific_fn
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc35_9.3(%sum.ref, %i.ref)
// CHECK:STDOUT:     %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:     %.loc34_19.11: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:     %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:     %.loc34_19.12: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc34_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc34_19.3: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:     %.loc34_19.13: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc34_19.3 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:     %Destroy.facet.loc34_19.4: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:     %.loc34_19.14: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc34_19.4 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc34_19.2)
// CHECK:STDOUT:     %.loc34_19.15: %Destroy.type = converted constants.%as_type.473, constants.%impl.elem1.3c5 [symbolic = %impl.elem1 (constants.%impl.elem1.3c5)]
// CHECK:STDOUT:     %.loc34_19.16: %Destroy.type = converted constants.%as_type.473, constants.%impl.elem1.3c5 [symbolic = %impl.elem1 (constants.%impl.elem1.3c5)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34(%self.param: ref %Optional.b97) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc34_19.1: ref %DefaultOptionalStorage.342 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.342, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.532) [concrete = constants.%Destroy.facet.468]
// CHECK:STDOUT:   %.loc34_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.342, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.468]
// CHECK:STDOUT:   %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.342, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.532) [concrete = constants.%Destroy.facet.468]
// CHECK:STDOUT:   %.loc34_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.342, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.468]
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
// CHECK:STDOUT:   %impl.elem2.loc49: %.f7b = impl_witness_access constants.%Iterate.impl_witness.fee, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.a20]
// CHECK:STDOUT:   %bound_method.loc49_19.1: <bound method> = bound_method %m.ref, %impl.elem2.loc49
// CHECK:STDOUT:   %specific_fn.loc49_19.1: <specific function> = specific_function %impl.elem2.loc49, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.b64) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.e52]
// CHECK:STDOUT:   %bound_method.loc49_19.2: <bound method> = bound_method %m.ref, %specific_fn.loc49_19.1
// CHECK:STDOUT:   %var.loc49: ref %tuple.type.b54 = var_storage invalid
// CHECK:STDOUT:   %.loc49_18.1: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc49: init %tuple.type.b54 to %var.loc49 = call %bound_method.loc49_19.2(%.loc49_18.1)
// CHECK:STDOUT:   assign %var.loc49, %T.as_type.as.Iterate.impl.NewCursor.call.loc49
// CHECK:STDOUT:   br !for.next.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc49:
// CHECK:STDOUT:   %impl.elem3.loc49: %.063 = impl_witness_access constants.%Iterate.impl_witness.fee, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.61d]
// CHECK:STDOUT:   %bound_method.loc49_19.3: <bound method> = bound_method %m.ref, %impl.elem3.loc49
// CHECK:STDOUT:   %specific_fn.loc49_19.2: <specific function> = specific_function %impl.elem3.loc49, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.b64) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.9db]
// CHECK:STDOUT:   %bound_method.loc49_19.4: <bound method> = bound_method %m.ref, %specific_fn.loc49_19.2
// CHECK:STDOUT:   %.loc49_19.1: ref %Optional.b97 = temporary_storage
// CHECK:STDOUT:   %.loc49_18.2: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc49: init %Optional.b97 to %.loc49_19.1 = call %bound_method.loc49_19.4(%.loc49_18.2, %var.loc49)
// CHECK:STDOUT:   %.loc49_19.2: ref %Optional.b97 = temporary %.loc49_19.1, %T.as_type.as.Iterate.impl.Next.call.loc49
// CHECK:STDOUT:   %.loc49_19.3: %Optional.HasValue.type.d7a = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.HasValue.448]
// CHECK:STDOUT:   %HasValue.ref.loc49: %Optional.HasValue.type.d7a = name_ref HasValue, %.loc49_19.3 [concrete = constants.%Optional.HasValue.448]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc49: <bound method> = bound_method %.loc49_19.2, %HasValue.ref.loc49
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc49: <specific function> = specific_function %HasValue.ref.loc49, @Optional.HasValue(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.HasValue.specific_fn.ed6]
// CHECK:STDOUT:   %bound_method.loc49_19.5: <bound method> = bound_method %.loc49_19.2, %Optional.HasValue.specific_fn.loc49
// CHECK:STDOUT:   %.loc49_19.4: %Optional.b97 = acquire_value %.loc49_19.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc49: init bool = call %bound_method.loc49_19.5(%.loc49_19.4)
// CHECK:STDOUT:   %.loc49_19.5: bool = value_of_initializer %Optional.HasValue.call.loc49
// CHECK:STDOUT:   %.loc49_19.6: bool = converted %Optional.HasValue.call.loc49, %.loc49_19.5
// CHECK:STDOUT:   if %.loc49_19.6 br !for.body.loc49 else br !for.done.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc49:
// CHECK:STDOUT:   %.loc49_19.7: %Optional.Get.type.e83 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.Get.c01]
// CHECK:STDOUT:   %Get.ref.loc49: %Optional.Get.type.e83 = name_ref Get, %.loc49_19.7 [concrete = constants.%Optional.Get.c01]
// CHECK:STDOUT:   %Optional.Get.bound.loc49: <bound method> = bound_method %.loc49_19.2, %Get.ref.loc49
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc49: <specific function> = specific_function %Get.ref.loc49, @Optional.Get(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.Get.specific_fn.ae6]
// CHECK:STDOUT:   %bound_method.loc49_19.6: <bound method> = bound_method %.loc49_19.2, %Optional.Get.specific_fn.loc49
// CHECK:STDOUT:   %.loc49_19.8: %Optional.b97 = acquire_value %.loc49_19.2
// CHECK:STDOUT:   %Optional.Get.call.loc49: init %i32 = call %bound_method.loc49_19.6(%.loc49_19.8)
// CHECK:STDOUT:   %.loc49_19.9: %i32 = value_of_initializer %Optional.Get.call.loc49
// CHECK:STDOUT:   %.loc49_19.10: %i32 = converted %Optional.Get.call.loc49, %.loc49_19.9
// CHECK:STDOUT:   %i32.loc49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i.loc49: %i32 = wrapper_binding i, %.loc49_19.10
// CHECK:STDOUT:   %sum.ref.loc50: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref.loc50: %i32 = name_ref i, %i.loc49
// CHECK:STDOUT:   %impl.elem0.loc50: %.cbb = impl_witness_access constants.%AddAssignWith.impl_witness.07a, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.2]
// CHECK:STDOUT:   %bound_method.loc50_9.1: <bound method> = bound_method %sum.ref.loc50, %impl.elem0.loc50
// CHECK:STDOUT:   %specific_fn.loc50: <specific function> = specific_function %impl.elem0.loc50, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.1]
// CHECK:STDOUT:   %bound_method.loc50_9.2: <bound method> = bound_method %sum.ref.loc50, %specific_fn.loc50
// CHECK:STDOUT:   %.loc50: %Int.as.AddAssignWith.impl.Op.type.013ff3.1 = specific_constant imports.%Core.Op.33c, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.1]
// CHECK:STDOUT:   %Op.ref.loc50: %Int.as.AddAssignWith.impl.Op.type.013ff3.1 = name_ref Op, %.loc50 [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.1]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.bound.loc50: <bound method> = bound_method %sum.ref.loc50, %Op.ref.loc50
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.loc50: <specific function> = specific_function %Op.ref.loc50, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.2]
// CHECK:STDOUT:   %bound_method.loc50_9.3: <bound method> = bound_method %sum.ref.loc50, %Int.as.AddAssignWith.impl.Op.specific_fn.loc50
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call.loc50: init %empty_tuple.type = call %bound_method.loc50_9.3(%sum.ref.loc50, %i.ref.loc50)
// CHECK:STDOUT:   %Destroy.facet.loc49_19.1: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc49_19.11: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc49_19.1 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.2: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc49_19.12: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc49_19.2 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc49_19.2)
// CHECK:STDOUT:   br !for.next.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc49:
// CHECK:STDOUT:   %Destroy.facet.loc49_19.3: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc49_19.13: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc49_19.3 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.4: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc49_19.14: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc49_19.4 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc49_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc49_19.5: %Destroy.type = facet_value constants.%tuple.type.b54, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e2e) [concrete = constants.%Destroy.facet.d17]
// CHECK:STDOUT:   %.loc49_19.15: %Destroy.type = converted constants.%tuple.type.b54, %Destroy.facet.loc49_19.5 [concrete = constants.%Destroy.facet.d17]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.6: %Destroy.type = facet_value constants.%tuple.type.b54, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e2e) [concrete = constants.%Destroy.facet.d17]
// CHECK:STDOUT:   %.loc49_19.16: %Destroy.type = converted constants.%tuple.type.b54, %Destroy.facet.loc49_19.6 [concrete = constants.%Destroy.facet.d17]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var.loc49)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc55: %pattern_type.d94 = value_binding_pattern i [concrete = constants.%i.patt.dd2]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %ConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2.loc55: %.0a5 = impl_witness_access constants.%Iterate.impl_witness.693, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.dcf]
// CHECK:STDOUT:   %bound_method.loc55_19.1: <bound method> = bound_method %c.ref, %impl.elem2.loc55
// CHECK:STDOUT:   %specific_fn.loc55_19.1: <specific function> = specific_function %impl.elem2.loc55, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.eab) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.0ba]
// CHECK:STDOUT:   %bound_method.loc55_19.2: <bound method> = bound_method %c.ref, %specific_fn.loc55_19.1
// CHECK:STDOUT:   %var.loc55: ref %tuple.type.4be = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc55: init %tuple.type.4be to %var.loc55 = call %bound_method.loc55_19.2(%c.ref)
// CHECK:STDOUT:   assign %var.loc55, %T.as_type.as.Iterate.impl.NewCursor.call.loc55
// CHECK:STDOUT:   br !for.next.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc55:
// CHECK:STDOUT:   %impl.elem3.loc55: %.e72 = impl_witness_access constants.%Iterate.impl_witness.693, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.2c1]
// CHECK:STDOUT:   %bound_method.loc55_19.3: <bound method> = bound_method %c.ref, %impl.elem3.loc55
// CHECK:STDOUT:   %specific_fn.loc55_19.2: <specific function> = specific_function %impl.elem3.loc55, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.eab) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.9ad]
// CHECK:STDOUT:   %bound_method.loc55_19.4: <bound method> = bound_method %c.ref, %specific_fn.loc55_19.2
// CHECK:STDOUT:   %.loc55_19.1: ref %Optional.b97 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc55: init %Optional.b97 to %.loc55_19.1 = call %bound_method.loc55_19.4(%c.ref, %var.loc55)
// CHECK:STDOUT:   %.loc55_19.2: ref %Optional.b97 = temporary %.loc55_19.1, %T.as_type.as.Iterate.impl.Next.call.loc55
// CHECK:STDOUT:   %.loc55_19.3: %Optional.HasValue.type.d7a = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.HasValue.448]
// CHECK:STDOUT:   %HasValue.ref.loc55: %Optional.HasValue.type.d7a = name_ref HasValue, %.loc55_19.3 [concrete = constants.%Optional.HasValue.448]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc55: <bound method> = bound_method %.loc55_19.2, %HasValue.ref.loc55
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc55: <specific function> = specific_function %HasValue.ref.loc55, @Optional.HasValue(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.HasValue.specific_fn.ed6]
// CHECK:STDOUT:   %bound_method.loc55_19.5: <bound method> = bound_method %.loc55_19.2, %Optional.HasValue.specific_fn.loc55
// CHECK:STDOUT:   %.loc55_19.4: %Optional.b97 = acquire_value %.loc55_19.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc55: init bool = call %bound_method.loc55_19.5(%.loc55_19.4)
// CHECK:STDOUT:   %.loc55_19.5: bool = value_of_initializer %Optional.HasValue.call.loc55
// CHECK:STDOUT:   %.loc55_19.6: bool = converted %Optional.HasValue.call.loc55, %.loc55_19.5
// CHECK:STDOUT:   if %.loc55_19.6 br !for.body.loc55 else br !for.done.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc55:
// CHECK:STDOUT:   %.loc55_19.7: %Optional.Get.type.e83 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.Get.c01]
// CHECK:STDOUT:   %Get.ref.loc55: %Optional.Get.type.e83 = name_ref Get, %.loc55_19.7 [concrete = constants.%Optional.Get.c01]
// CHECK:STDOUT:   %Optional.Get.bound.loc55: <bound method> = bound_method %.loc55_19.2, %Get.ref.loc55
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc55: <specific function> = specific_function %Get.ref.loc55, @Optional.Get(constants.%OptionalStorage.facet.cc1) [concrete = constants.%Optional.Get.specific_fn.ae6]
// CHECK:STDOUT:   %bound_method.loc55_19.6: <bound method> = bound_method %.loc55_19.2, %Optional.Get.specific_fn.loc55
// CHECK:STDOUT:   %.loc55_19.8: %Optional.b97 = acquire_value %.loc55_19.2
// CHECK:STDOUT:   %Optional.Get.call.loc55: init %i32 = call %bound_method.loc55_19.6(%.loc55_19.8)
// CHECK:STDOUT:   %.loc55_19.9: %i32 = value_of_initializer %Optional.Get.call.loc55
// CHECK:STDOUT:   %.loc55_19.10: %i32 = converted %Optional.Get.call.loc55, %.loc55_19.9
// CHECK:STDOUT:   %i32.loc55: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i.loc55: %i32 = wrapper_binding i, %.loc55_19.10
// CHECK:STDOUT:   %sum.ref.loc56: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref.loc56: %i32 = name_ref i, %i.loc55
// CHECK:STDOUT:   %impl.elem0.loc56: %.cbb = impl_witness_access constants.%AddAssignWith.impl_witness.07a, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.2]
// CHECK:STDOUT:   %bound_method.loc56_9.1: <bound method> = bound_method %sum.ref.loc56, %impl.elem0.loc56
// CHECK:STDOUT:   %specific_fn.loc56: <specific function> = specific_function %impl.elem0.loc56, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.1]
// CHECK:STDOUT:   %bound_method.loc56_9.2: <bound method> = bound_method %sum.ref.loc56, %specific_fn.loc56
// CHECK:STDOUT:   %.loc56: %Int.as.AddAssignWith.impl.Op.type.013ff3.1 = specific_constant imports.%Core.Op.33c, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.1]
// CHECK:STDOUT:   %Op.ref.loc56: %Int.as.AddAssignWith.impl.Op.type.013ff3.1 = name_ref Op, %.loc56 [concrete = constants.%Int.as.AddAssignWith.impl.Op.653aca.1]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.bound.loc56: <bound method> = bound_method %sum.ref.loc56, %Op.ref.loc56
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.loc56: <specific function> = specific_function %Op.ref.loc56, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.52e) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.ce30a5.2]
// CHECK:STDOUT:   %bound_method.loc56_9.3: <bound method> = bound_method %sum.ref.loc56, %Int.as.AddAssignWith.impl.Op.specific_fn.loc56
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call.loc56: init %empty_tuple.type = call %bound_method.loc56_9.3(%sum.ref.loc56, %i.ref.loc56)
// CHECK:STDOUT:   %Destroy.facet.loc55_19.1: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc55_19.11: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc55_19.1 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.2: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc55_19.12: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc55_19.2 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc55_19.2)
// CHECK:STDOUT:   br !for.next.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc55:
// CHECK:STDOUT:   %Destroy.facet.loc55_19.3: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc55_19.13: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc55_19.3 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.4: %Destroy.type = facet_value constants.%Optional.b97, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.4d3) [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   %.loc55_19.14: %Destroy.type = converted constants.%Optional.b97, %Destroy.facet.loc55_19.4 [concrete = constants.%Destroy.facet.c0b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc55_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc55_19.5: %Destroy.type = facet_value constants.%tuple.type.4be, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.5af) [concrete = constants.%Destroy.facet.93f]
// CHECK:STDOUT:   %.loc55_19.15: %Destroy.type = converted constants.%tuple.type.4be, %Destroy.facet.loc55_19.5 [concrete = constants.%Destroy.facet.93f]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.6: %Destroy.type = facet_value constants.%tuple.type.4be, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.5af) [concrete = constants.%Destroy.facet.93f]
// CHECK:STDOUT:   %.loc55_19.16: %Destroy.type = converted constants.%tuple.type.4be, %Destroy.facet.loc55_19.6 [concrete = constants.%Destroy.facet.93f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%var.loc55)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.5f0
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.dd9
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.fff
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.cae) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%facet_value.cae
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%MutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e63
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.c79
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.94f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc30 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.fee
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.fbd
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.d0e
// CHECK:STDOUT:   %.loc34_19.17 => constants.%.f7b
// CHECK:STDOUT:   %impl.elem2.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.a20
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.e52
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.d17
// CHECK:STDOUT:   %as_type => constants.%tuple.type.b54
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.26d
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.614
// CHECK:STDOUT:   %.loc34_19.18 => constants.%.063
// CHECK:STDOUT:   %impl.elem3.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.Next.61d
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.9db
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.e00
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.8e2) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%facet_value.8e2
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.0ba
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.83e
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.c21
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc30 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.693
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.6c0
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.424
// CHECK:STDOUT:   %.loc34_19.17 => constants.%.0a5
// CHECK:STDOUT:   %impl.elem2.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.dcf
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.0ba
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.93f
// CHECK:STDOUT:   %as_type => constants.%tuple.type.4be
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.933
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.ab6
// CHECK:STDOUT:   %.loc34_19.18 => constants.%.e72
// CHECK:STDOUT:   %impl.elem3.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.Next.2c1
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.9ad
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.100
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
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.b0f: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.fb7: %Optional.Get.type.b0f = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.410: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.990: %Optional.HasValue.type.410 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.227: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.272: %T.as_type.as.OptionalStorage.impl.Get.type.227 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.7d5: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ce2: %T.as_type.as.OptionalStorage.impl.Has.type.7d5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.4ae: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.537: %T.as_type.as.OptionalStorage.impl.Some.type.4ae = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b3f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.243: %T.as_type.as.OptionalStorage.impl.None.type.b3f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.8f8: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.134: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.438: %T.as_type.as.Iterate.impl.Next.type.134 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.a75: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.309: %T.as_type.as.Iterate.impl.NewCursor.type.a75 = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.e28: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.989: type = tuple_type (%impl.elem0.8d9, %impl.elem1.e28) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.d81: <witness> = lookup_impl_witness %tuple.type.989, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.79a: <witness> = lookup_impl_witness %tuple.type.989, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.60a: %Destroy.type = facet_value %tuple.type.989, (%SubobjectDestroy.lookup_impl_witness.d81, %DestroyImpl.lookup_impl_witness.79a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.dd9: <witness> = lookup_impl_witness %impl.elem0.7e9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.ec5: <witness> = lookup_impl_witness %impl.elem0.7e9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.513: <witness> = lookup_impl_witness %impl.elem0.7e9, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.994: %facet_type.130 = facet_value %impl.elem0.7e9, (%SubobjectDestroy.lookup_impl_witness.dd9, %DestroyImpl.lookup_impl_witness.ec5, %Copy.lookup_impl_witness.513) [symbolic]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ecc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.09e) [concrete]
// CHECK:STDOUT:   %const.879: type = const_type %DiffValueType [concrete]
// CHECK:STDOUT:   %ptr.816: type = ptr_type %const.879 [concrete]
// CHECK:STDOUT:   %ptr.cd0: type = ptr_type %DiffValueType [concrete]
// CHECK:STDOUT:   %DiffValueType.Op.type.6b3357.2: type = fn_type @DiffValueType.Op.2 [concrete]
// CHECK:STDOUT:   %DiffValueType.Op.c06794.2: %DiffValueType.Op.type.6b3357.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3a1: <witness> = custom_witness (%DiffValueType.Op.c06794.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.382: %facet_type.130 = facet_value %DiffValueType, (%custom_witness.5df, %DestroyImpl.impl_witness.ecc, %custom_witness.3a1) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.10c: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.382> [concrete]
// CHECK:STDOUT:   %pattern_type.397: type = pattern_type %Iterate_where.type.10c [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.397 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.10c = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.4f9: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.patt.b46: %pattern_type.4f9 = ref_binding_pattern r [symbolic]
// CHECK:STDOUT:   %r.param_patt.4b8: %pattern_type.4f9 = var_param_pattern %r.patt.b46 [symbolic]
// CHECK:STDOUT:   %i.patt.ec6: %pattern_type.149 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.e3a: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.ee9: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.e3a) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.0de: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.ee9) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.20b: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.ee9) [symbolic]
// CHECK:STDOUT:   %.7fc: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.0de, %Iterate.facet.ee9 [symbolic]
// CHECK:STDOUT:   %impl.elem2.168: %.7fc = impl_witness_access %Iterate.lookup_impl_witness.e3a, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.e09: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.e3a, element1 [symbolic]
// CHECK:STDOUT:   %as_type.58c: type = facet_access_type %impl.elem1.e09 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.244: <specific function> = specific_impl_function %impl.elem2.168, @Iterate.WithSelf.NewCursor(%Iterate.facet.ee9) [symbolic]
// CHECK:STDOUT:   %.9a6: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.20b, %Iterate.facet.ee9 [symbolic]
// CHECK:STDOUT:   %impl.elem3.f7b: %.9a6 = impl_witness_access %Iterate.lookup_impl_witness.e3a, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.4a9: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.382) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.7a8: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.382) [concrete]
// CHECK:STDOUT:   %Destroy.facet.268: %Destroy.type = facet_value %DiffValueType, (%custom_witness.5df, %DestroyImpl.impl_witness.ecc) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.9a7: %Destroy.type = facet_value %DefaultOptionalStorage.4a9, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.7a8) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.a7a: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.382) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.533: %OptionalStorage.type = facet_value %DiffValueType, (%OptionalStorage.impl_witness.a7a) [concrete]
// CHECK:STDOUT:   %Optional.0c3: type = class_type @Optional, @Optional(%OptionalStorage.facet.533) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.d3d: <specific function> = specific_impl_function %impl.elem3.f7b, @Iterate.WithSelf.Next(%Iterate.facet.ee9) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.9ec: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.533) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.ded: %Optional.HasValue.type.9ec = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.0b9: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.533) [concrete]
// CHECK:STDOUT:   %Optional.Get.cb7: %Optional.Get.type.0b9 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.573: <specific function> = specific_function %Optional.HasValue.ded, @Optional.HasValue(%OptionalStorage.facet.533) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.865: <specific function> = specific_function %Optional.Get.cb7, @Optional.Get(%OptionalStorage.facet.533) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc44 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.658: %SubobjectDestroy.type = facet_value %Optional.0c3, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a7a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.658) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6c0: %Destroy.type = facet_value %Optional.0c3, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.a7a) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.35c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.2c5) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.1: %Iterator.Op.type.52fc60.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ef9: <witness> = custom_witness (%DiffValueType, %Iterator.Op.8264f7.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.2: %Iterator.Op.type.52fc60.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3e8: <witness> = custom_witness (%Iterator.Op.8264f7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8f8: %SubobjectDestroy.type = facet_value %Iterator.8c4, (%custom_witness.3e8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.02c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8f8) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.3: %Iterator.Op.type.52fc60.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5d8: <witness> = custom_witness (%Iterator.Op.8264f7.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.1: type = fn_type @Equal.1 [concrete]
// CHECK:STDOUT:   %Equal.285b15.1: %Equal.type.ca8475.1 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.1: type = fn_type @NotEqual.1 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.1: %NotEqual.type.53d9ee.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d609: <witness> = custom_witness (%Equal.285b15.1, %NotEqual.119263.1), @EqWith, @EqWith(%Sentinel.10f) [concrete]
// CHECK:STDOUT:   %facet_value.59d: %CppRange_where.type.4d3 = facet_value %DiffMutableRange, (%custom_witness.a00, %DestroyImpl.impl_witness.35c, %custom_witness.5df, %DestroyImpl.impl_witness.ecc, %custom_witness.3a1, %custom_witness.3e8, %DestroyImpl.impl_witness.02c, %custom_witness.ef9, %custom_witness.5d8, %custom_witness.d609, %custom_witness.17c) [concrete]
// CHECK:STDOUT:   %tuple.type.ae9: type = tuple_type (%Iterator.8c4, %Sentinel.10f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.935: %SubobjectDestroy.type = facet_value %tuple.type.ae9, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e60: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.935) [concrete]
// CHECK:STDOUT:   %Destroy.facet.2bb: %Destroy.type = facet_value %tuple.type.ae9, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.e60) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.2e8: <witness> = impl_witness imports.%Iterate.impl_witness_table.080, @T.as_type.as.Iterate.impl(%facet_value.59d) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.cc4: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.59d) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.0fe: %T.as_type.as.Iterate.impl.NewCursor.type.cc4 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.d49: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.59d) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.cab: %T.as_type.as.Iterate.impl.Next.type.d49 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.158: %Iterate_where.type.10c = facet_value %DiffMutableRange, (%Iterate.impl_witness.2e8) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d9b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6f9) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.1: type = fn_type @Iterator.Op.4 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.1: %Iterator.Op.type.b35306.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bb2: <witness> = custom_witness (%DiffValueType, %Iterator.Op.97003a.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.2: type = fn_type @Iterator.Op.5 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.2: %Iterator.Op.type.b35306.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ff8: <witness> = custom_witness (%Iterator.Op.97003a.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.ad2: %SubobjectDestroy.type = facet_value %Iterator.7ad, (%custom_witness.ff8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a3a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.ad2) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.3: type = fn_type @Iterator.Op.6 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.3: %Iterator.Op.type.b35306.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0ca: <witness> = custom_witness (%Iterator.Op.97003a.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.2: type = fn_type @Equal.2 [concrete]
// CHECK:STDOUT:   %Equal.285b15.2: %Equal.type.ca8475.2 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.2: type = fn_type @NotEqual.2 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.2: %NotEqual.type.53d9ee.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5a2: <witness> = custom_witness (%Equal.285b15.2, %NotEqual.119263.2), @EqWith, @EqWith(%Sentinel.f0f) [concrete]
// CHECK:STDOUT:   %facet_value.7fe: %CppRange_where.type.4d3 = facet_value %DiffConstRange, (%custom_witness.30c, %DestroyImpl.impl_witness.d9b, %custom_witness.5df, %DestroyImpl.impl_witness.ecc, %custom_witness.3a1, %custom_witness.ff8, %DestroyImpl.impl_witness.a3a, %custom_witness.bb2, %custom_witness.0ca, %custom_witness.5a2, %custom_witness.c1b) [concrete]
// CHECK:STDOUT:   %tuple.type.198: type = tuple_type (%Iterator.7ad, %Sentinel.f0f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.10 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.c8f: %SubobjectDestroy.type = facet_value %tuple.type.198, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.4f3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.c8f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.515: %Destroy.type = facet_value %tuple.type.198, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.4f3) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.174: <witness> = impl_witness imports.%Iterate.impl_witness_table.080, @T.as_type.as.Iterate.impl(%facet_value.7fe) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.d3a: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.7fe) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.04e: %T.as_type.as.Iterate.impl.NewCursor.type.d3a = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.bfa: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.7fe) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.007: %T.as_type.as.Iterate.impl.Next.type.bfa = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.c5b: %Iterate_where.type.10c = facet_value %DiffConstRange, (%Iterate.impl_witness.174) [concrete]
// CHECK:STDOUT:   %r.patt.9c0: %pattern_type.7dd = ref_binding_pattern r [concrete]
// CHECK:STDOUT:   %r.param_patt.992: %pattern_type.7dd = var_param_pattern %r.patt.9c0 [concrete]
// CHECK:STDOUT:   %Iterate.facet.396: %Iterate.type = facet_value %DiffMutableRange, (%Iterate.impl_witness.2e8) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.663: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.396) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.605: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.396) [concrete]
// CHECK:STDOUT:   %.eaad: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.663, %Iterate.facet.396 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.cde: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.0fe, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.59d) [concrete]
// CHECK:STDOUT:   %.b66: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.605, %Iterate.facet.396 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.745: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.cab, @T.as_type.as.Iterate.impl.Next(%facet_value.59d) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.cea: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.2bb) [concrete]
// CHECK:STDOUT:   %Iterate.facet.0cd: %Iterate.type = facet_value %DiffConstRange, (%Iterate.impl_witness.174) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.1c5: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.0cd) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.4c2: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.0cd) [concrete]
// CHECK:STDOUT:   %.2fd: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.1c5, %Iterate.facet.0cd [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.add: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.04e, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.7fe) [concrete]
// CHECK:STDOUT:   %.246: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.4c2, %Iterate.facet.0cd [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.63b: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.007, @T.as_type.as.Iterate.impl.Next(%facet_value.7fe) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.b86: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.515) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.35e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b3f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.243)]
// CHECK:STDOUT:   %Core.import_ref.c55: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.4ae) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.537)]
// CHECK:STDOUT:   %Core.import_ref.983: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.7d5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ce2)]
// CHECK:STDOUT:   %Core.import_ref.77c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.227) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.272)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.35e, %Core.import_ref.c55, %Core.import_ref.983, %Core.import_ref.77c, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.ff7: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.ff7), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.20e: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.a75) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.309)]
// CHECK:STDOUT:   %Core.import_ref.c76: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.134) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.438)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.080 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.20e, %Core.import_ref.c76), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %DiffValueType.decl: type = class_decl @DiffValueType [concrete = constants.%DiffValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.29e: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.29e), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DiffMutableRange.decl: type = class_decl @DiffMutableRange [concrete = constants.%DiffMutableRange] {} {}
// CHECK:STDOUT:   %DiffConstRange.decl: type = class_decl @DiffConstRange [concrete = constants.%DiffConstRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc40_17.2: %Iterate_where.type.10c) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc40_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.e3a)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc40_79.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.ee9)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.0de)]
// CHECK:STDOUT:   %.loc44_33.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc44_33.20 (constants.%.7fc)]
// CHECK:STDOUT:   %impl.elem2.loc44_33.2: @TestIterate.%.loc44_33.20 (%.7fc) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc44_33.2 (constants.%impl.elem2.168)]
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3: <specific function> = specific_impl_function %impl.elem2.loc44_33.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc44_33.3 (constants.%specific_impl_fn.244)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.20b)]
// CHECK:STDOUT:   %.loc44_33.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc44_33.21 (constants.%.9a6)]
// CHECK:STDOUT:   %impl.elem3.loc44_33.2: @TestIterate.%.loc44_33.21 (%.9a6) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc44_33.2 (constants.%impl.elem3.f7b)]
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4: <specific function> = specific_impl_function %impl.elem3.loc44_33.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc44_33.4 (constants.%specific_impl_fn.d3d)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: ref @TestIterate.%R.as_type.loc40_79.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.149 = value_binding_pattern i [concrete = constants.%i.patt.ec6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: ref @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc44_33.1: @TestIterate.%.loc44_33.20 (%.7fc) = impl_witness_access constants.%Iterate.lookup_impl_witness.e3a, element2 [symbolic = %impl.elem2.loc44_33.2 (constants.%impl.elem2.168)]
// CHECK:STDOUT:     %bound_method.loc44_33.1: <bound method> = bound_method %r.ref, %impl.elem2.loc44_33.1
// CHECK:STDOUT:     %specific_impl_fn.loc44_33.1: <specific function> = specific_impl_function %impl.elem2.loc44_33.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.ee9) [symbolic = %specific_impl_fn.loc44_33.3 (constants.%specific_impl_fn.244)]
// CHECK:STDOUT:     %bound_method.loc44_33.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc44_33.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.58c) = var_storage invalid
// CHECK:STDOUT:     %.loc44_32.1: @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.58c) to %var = call %bound_method.loc44_33.2(%.loc44_32.1)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc44_33.1: @TestIterate.%.loc44_33.21 (%.9a6) = impl_witness_access constants.%Iterate.lookup_impl_witness.e3a, element3 [symbolic = %impl.elem3.loc44_33.2 (constants.%impl.elem3.f7b)]
// CHECK:STDOUT:     %bound_method.loc44_33.3: <bound method> = bound_method %r.ref, %impl.elem3.loc44_33.1
// CHECK:STDOUT:     %specific_impl_fn.loc44_33.2: <specific function> = specific_impl_function %impl.elem3.loc44_33.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.ee9) [symbolic = %specific_impl_fn.loc44_33.4 (constants.%specific_impl_fn.d3d)]
// CHECK:STDOUT:     %bound_method.loc44_33.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc44_33.2
// CHECK:STDOUT:     %.loc44_33.1: ref %Optional.0c3 = temporary_storage
// CHECK:STDOUT:     %.loc44_32.2: @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.0c3 to %.loc44_33.1 = call %bound_method.loc44_33.4(%.loc44_32.2, %var)
// CHECK:STDOUT:     %.loc44_33.2: ref %Optional.0c3 = temporary %.loc44_33.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc44_33.3: %Optional.HasValue.type.9ec = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.HasValue.ded]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.9ec = name_ref HasValue, %.loc44_33.3 [concrete = constants.%Optional.HasValue.ded]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc44_33.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.HasValue.specific_fn.573]
// CHECK:STDOUT:     %bound_method.loc44_33.5: <bound method> = bound_method %.loc44_33.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc44_33.4: %Optional.0c3 = acquire_value %.loc44_33.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc44_33.5(%.loc44_33.4)
// CHECK:STDOUT:     %.loc44_33.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc44_33.6: bool = converted %Optional.HasValue.call, %.loc44_33.5
// CHECK:STDOUT:     if %.loc44_33.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc44_33.7: %Optional.Get.type.0b9 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.Get.cb7]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.0b9 = name_ref Get, %.loc44_33.7 [concrete = constants.%Optional.Get.cb7]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc44_33.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.Get.specific_fn.865]
// CHECK:STDOUT:     %bound_method.loc44_33.6: <bound method> = bound_method %.loc44_33.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc44_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:     %.loc44_33.9: %Optional.0c3 = acquire_value %.loc44_33.2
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
// CHECK:STDOUT:     %Destroy.facet.loc44_33.1: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.ecc) [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:     %.loc44_33.12: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc44_33.1 [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.2: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.ecc) [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:     %.loc44_33.13: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc44_33.2 [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc44_33.10)
// CHECK:STDOUT:     %Destroy.facet.loc44_33.3: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:     %.loc44_33.14: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc44_33.3 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.4: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:     %.loc44_33.15: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc44_33.4 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc44_33.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc44_33.5: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:     %.loc44_33.16: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc44_33.5 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.6: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:     %.loc44_33.17: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc44_33.6 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc44_33.2)
// CHECK:STDOUT:     %.loc44_33.18: %Destroy.type = converted constants.%as_type.58c, constants.%impl.elem1.e09 [symbolic = %impl.elem1 (constants.%impl.elem1.e09)]
// CHECK:STDOUT:     %.loc44_33.19: %Destroy.type = converted constants.%as_type.58c, constants.%impl.elem1.e09 [symbolic = %impl.elem1 (constants.%impl.elem1.e09)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc44(%self.param: ref %Optional.0c3) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc44_33.1: ref %DefaultOptionalStorage.4a9 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc44_33.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.4a9, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.7a8) [concrete = constants.%Destroy.facet.9a7]
// CHECK:STDOUT:   %.loc44_33.2: %Destroy.type = converted constants.%DefaultOptionalStorage.4a9, %Destroy.facet.loc44_33.1 [concrete = constants.%Destroy.facet.9a7]
// CHECK:STDOUT:   %Destroy.facet.loc44_33.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.4a9, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.7a8) [concrete = constants.%Destroy.facet.9a7]
// CHECK:STDOUT:   %.loc44_33.3: %Destroy.type = converted constants.%DefaultOptionalStorage.4a9, %Destroy.facet.loc44_33.2 [concrete = constants.%Destroy.facet.9a7]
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
// CHECK:STDOUT:   %impl.elem2.loc59: %.eaad = impl_witness_access constants.%Iterate.impl_witness.2e8, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.0fe]
// CHECK:STDOUT:   %bound_method.loc59_33.1: <bound method> = bound_method %m.ref, %impl.elem2.loc59
// CHECK:STDOUT:   %specific_fn.loc59_33.1: <specific function> = specific_function %impl.elem2.loc59, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.59d) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.cde]
// CHECK:STDOUT:   %bound_method.loc59_33.2: <bound method> = bound_method %m.ref, %specific_fn.loc59_33.1
// CHECK:STDOUT:   %var.loc59: ref %tuple.type.ae9 = var_storage invalid
// CHECK:STDOUT:   %.loc59_32.1: %DiffMutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc59: init %tuple.type.ae9 to %var.loc59 = call %bound_method.loc59_33.2(%.loc59_32.1)
// CHECK:STDOUT:   assign %var.loc59, %T.as_type.as.Iterate.impl.NewCursor.call.loc59
// CHECK:STDOUT:   br !for.next.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc59:
// CHECK:STDOUT:   %impl.elem3.loc59: %.b66 = impl_witness_access constants.%Iterate.impl_witness.2e8, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.cab]
// CHECK:STDOUT:   %bound_method.loc59_33.3: <bound method> = bound_method %m.ref, %impl.elem3.loc59
// CHECK:STDOUT:   %specific_fn.loc59_33.2: <specific function> = specific_function %impl.elem3.loc59, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.59d) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.745]
// CHECK:STDOUT:   %bound_method.loc59_33.4: <bound method> = bound_method %m.ref, %specific_fn.loc59_33.2
// CHECK:STDOUT:   %.loc59_33.1: ref %Optional.0c3 = temporary_storage
// CHECK:STDOUT:   %.loc59_32.2: %DiffMutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc59: init %Optional.0c3 to %.loc59_33.1 = call %bound_method.loc59_33.4(%.loc59_32.2, %var.loc59)
// CHECK:STDOUT:   %.loc59_33.2: ref %Optional.0c3 = temporary %.loc59_33.1, %T.as_type.as.Iterate.impl.Next.call.loc59
// CHECK:STDOUT:   %.loc59_33.3: %Optional.HasValue.type.9ec = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.HasValue.ded]
// CHECK:STDOUT:   %HasValue.ref.loc59: %Optional.HasValue.type.9ec = name_ref HasValue, %.loc59_33.3 [concrete = constants.%Optional.HasValue.ded]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc59: <bound method> = bound_method %.loc59_33.2, %HasValue.ref.loc59
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc59: <specific function> = specific_function %HasValue.ref.loc59, @Optional.HasValue(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.HasValue.specific_fn.573]
// CHECK:STDOUT:   %bound_method.loc59_33.5: <bound method> = bound_method %.loc59_33.2, %Optional.HasValue.specific_fn.loc59
// CHECK:STDOUT:   %.loc59_33.4: %Optional.0c3 = acquire_value %.loc59_33.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc59: init bool = call %bound_method.loc59_33.5(%.loc59_33.4)
// CHECK:STDOUT:   %.loc59_33.5: bool = value_of_initializer %Optional.HasValue.call.loc59
// CHECK:STDOUT:   %.loc59_33.6: bool = converted %Optional.HasValue.call.loc59, %.loc59_33.5
// CHECK:STDOUT:   if %.loc59_33.6 br !for.body.loc59 else br !for.done.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc59:
// CHECK:STDOUT:   %.loc59_33.7: %Optional.Get.type.0b9 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.Get.cb7]
// CHECK:STDOUT:   %Get.ref.loc59: %Optional.Get.type.0b9 = name_ref Get, %.loc59_33.7 [concrete = constants.%Optional.Get.cb7]
// CHECK:STDOUT:   %Optional.Get.bound.loc59: <bound method> = bound_method %.loc59_33.2, %Get.ref.loc59
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc59: <specific function> = specific_function %Get.ref.loc59, @Optional.Get(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.Get.specific_fn.865]
// CHECK:STDOUT:   %bound_method.loc59_33.6: <bound method> = bound_method %.loc59_33.2, %Optional.Get.specific_fn.loc59
// CHECK:STDOUT:   %.loc59_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:   %.loc59_33.9: %Optional.0c3 = acquire_value %.loc59_33.2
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
// CHECK:STDOUT:   %Destroy.facet.loc59_33.1: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.ecc) [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   %.loc59_33.12: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc59_33.1 [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.2: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.ecc) [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   %.loc59_33.13: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc59_33.2 [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc59_33.10)
// CHECK:STDOUT:   %Destroy.facet.loc59_33.3: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %.loc59_33.14: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc59_33.3 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.4: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %.loc59_33.15: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc59_33.4 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc59_33.2)
// CHECK:STDOUT:   br !for.next.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc59:
// CHECK:STDOUT:   %Destroy.facet.loc59_33.5: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %.loc59_33.16: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc59_33.5 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.6: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %.loc59_33.17: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc59_33.6 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc59_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_33.7: %Destroy.type = facet_value constants.%tuple.type.ae9, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.e60) [concrete = constants.%Destroy.facet.2bb]
// CHECK:STDOUT:   %.loc59_33.18: %Destroy.type = converted constants.%tuple.type.ae9, %Destroy.facet.loc59_33.7 [concrete = constants.%Destroy.facet.2bb]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.8: %Destroy.type = facet_value constants.%tuple.type.ae9, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.e60) [concrete = constants.%Destroy.facet.2bb]
// CHECK:STDOUT:   %.loc59_33.19: %Destroy.type = converted constants.%tuple.type.ae9, %Destroy.facet.loc59_33.8 [concrete = constants.%Destroy.facet.2bb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var.loc59)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc63: %pattern_type.149 = value_binding_pattern i [concrete = constants.%i.patt.ec6]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %DiffConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2.loc63: %.2fd = impl_witness_access constants.%Iterate.impl_witness.174, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.04e]
// CHECK:STDOUT:   %bound_method.loc63_33.1: <bound method> = bound_method %c.ref, %impl.elem2.loc63
// CHECK:STDOUT:   %specific_fn.loc63_33.1: <specific function> = specific_function %impl.elem2.loc63, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.7fe) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.add]
// CHECK:STDOUT:   %bound_method.loc63_33.2: <bound method> = bound_method %c.ref, %specific_fn.loc63_33.1
// CHECK:STDOUT:   %var.loc63: ref %tuple.type.198 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc63: init %tuple.type.198 to %var.loc63 = call %bound_method.loc63_33.2(%c.ref)
// CHECK:STDOUT:   assign %var.loc63, %T.as_type.as.Iterate.impl.NewCursor.call.loc63
// CHECK:STDOUT:   br !for.next.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc63:
// CHECK:STDOUT:   %impl.elem3.loc63: %.246 = impl_witness_access constants.%Iterate.impl_witness.174, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.007]
// CHECK:STDOUT:   %bound_method.loc63_33.3: <bound method> = bound_method %c.ref, %impl.elem3.loc63
// CHECK:STDOUT:   %specific_fn.loc63_33.2: <specific function> = specific_function %impl.elem3.loc63, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.7fe) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.63b]
// CHECK:STDOUT:   %bound_method.loc63_33.4: <bound method> = bound_method %c.ref, %specific_fn.loc63_33.2
// CHECK:STDOUT:   %.loc63_33.1: ref %Optional.0c3 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc63: init %Optional.0c3 to %.loc63_33.1 = call %bound_method.loc63_33.4(%c.ref, %var.loc63)
// CHECK:STDOUT:   %.loc63_33.2: ref %Optional.0c3 = temporary %.loc63_33.1, %T.as_type.as.Iterate.impl.Next.call.loc63
// CHECK:STDOUT:   %.loc63_33.3: %Optional.HasValue.type.9ec = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.HasValue.ded]
// CHECK:STDOUT:   %HasValue.ref.loc63: %Optional.HasValue.type.9ec = name_ref HasValue, %.loc63_33.3 [concrete = constants.%Optional.HasValue.ded]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc63: <bound method> = bound_method %.loc63_33.2, %HasValue.ref.loc63
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc63: <specific function> = specific_function %HasValue.ref.loc63, @Optional.HasValue(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.HasValue.specific_fn.573]
// CHECK:STDOUT:   %bound_method.loc63_33.5: <bound method> = bound_method %.loc63_33.2, %Optional.HasValue.specific_fn.loc63
// CHECK:STDOUT:   %.loc63_33.4: %Optional.0c3 = acquire_value %.loc63_33.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc63: init bool = call %bound_method.loc63_33.5(%.loc63_33.4)
// CHECK:STDOUT:   %.loc63_33.5: bool = value_of_initializer %Optional.HasValue.call.loc63
// CHECK:STDOUT:   %.loc63_33.6: bool = converted %Optional.HasValue.call.loc63, %.loc63_33.5
// CHECK:STDOUT:   if %.loc63_33.6 br !for.body.loc63 else br !for.done.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc63:
// CHECK:STDOUT:   %.loc63_33.7: %Optional.Get.type.0b9 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.Get.cb7]
// CHECK:STDOUT:   %Get.ref.loc63: %Optional.Get.type.0b9 = name_ref Get, %.loc63_33.7 [concrete = constants.%Optional.Get.cb7]
// CHECK:STDOUT:   %Optional.Get.bound.loc63: <bound method> = bound_method %.loc63_33.2, %Get.ref.loc63
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc63: <specific function> = specific_function %Get.ref.loc63, @Optional.Get(constants.%OptionalStorage.facet.533) [concrete = constants.%Optional.Get.specific_fn.865]
// CHECK:STDOUT:   %bound_method.loc63_33.6: <bound method> = bound_method %.loc63_33.2, %Optional.Get.specific_fn.loc63
// CHECK:STDOUT:   %.loc63_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:   %.loc63_33.9: %Optional.0c3 = acquire_value %.loc63_33.2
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
// CHECK:STDOUT:   %Destroy.facet.loc63_33.1: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.ecc) [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   %.loc63_33.12: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc63_33.1 [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.2: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.ecc) [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   %.loc63_33.13: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc63_33.2 [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc63_33.10)
// CHECK:STDOUT:   %Destroy.facet.loc63_33.3: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %.loc63_33.14: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc63_33.3 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.4: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %.loc63_33.15: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc63_33.4 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%.loc63_33.2)
// CHECK:STDOUT:   br !for.next.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc63:
// CHECK:STDOUT:   %Destroy.facet.loc63_33.5: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %.loc63_33.16: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc63_33.5 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.6: %Destroy.type = facet_value constants.%Optional.0c3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   %.loc63_33.17: %Destroy.type = converted constants.%Optional.0c3, %Destroy.facet.loc63_33.6 [concrete = constants.%Destroy.facet.6c0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc63_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc63_33.7: %Destroy.type = facet_value constants.%tuple.type.198, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.4f3) [concrete = constants.%Destroy.facet.515]
// CHECK:STDOUT:   %.loc63_33.18: %Destroy.type = converted constants.%tuple.type.198, %Destroy.facet.loc63_33.7 [concrete = constants.%Destroy.facet.515]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.8: %Destroy.type = facet_value constants.%tuple.type.198, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.4f3) [concrete = constants.%Destroy.facet.515]
// CHECK:STDOUT:   %.loc63_33.19: %Destroy.type = converted constants.%tuple.type.198, %Destroy.facet.loc63_33.8 [concrete = constants.%Destroy.facet.515]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%var.loc63)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4f9
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.b46
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.4b8
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.158) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%facet_value.158
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%DiffMutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.611
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.5fe
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.a4b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc40 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.2e8
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.396
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.663
// CHECK:STDOUT:   %.loc44_33.20 => constants.%.eaad
// CHECK:STDOUT:   %impl.elem2.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.0fe
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.cde
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.2bb
// CHECK:STDOUT:   %as_type => constants.%tuple.type.ae9
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.34d
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.605
// CHECK:STDOUT:   %.loc44_33.21 => constants.%.b66
// CHECK:STDOUT:   %impl.elem3.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.Next.cab
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.745
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.cea
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.c5b) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%facet_value.c5b
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%DiffConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.7dd
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.9c0
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.992
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc40 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.174
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.0cd
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.1c5
// CHECK:STDOUT:   %.loc44_33.20 => constants.%.2fd
// CHECK:STDOUT:   %impl.elem2.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.04e
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.add
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.515
// CHECK:STDOUT:   %as_type => constants.%tuple.type.198
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.6be
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.4c2
// CHECK:STDOUT:   %.loc44_33.21 => constants.%.246
// CHECK:STDOUT:   %impl.elem3.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.Next.007
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.63b
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.b86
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
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.b0f: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.fb7: %Optional.Get.type.b0f = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.410: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.990: %Optional.HasValue.type.410 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.227: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.272: %T.as_type.as.OptionalStorage.impl.Get.type.227 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.7d5: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ce2: %T.as_type.as.OptionalStorage.impl.Has.type.7d5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.4ae: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.537: %T.as_type.as.OptionalStorage.impl.Some.type.4ae = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b3f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.243: %T.as_type.as.OptionalStorage.impl.None.type.b3f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.8f8: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.134: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.438: %T.as_type.as.Iterate.impl.Next.type.134 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.a75: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.309: %T.as_type.as.Iterate.impl.NewCursor.type.a75 = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.e28: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.989: type = tuple_type (%impl.elem0.8d9, %impl.elem1.e28) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.d81: <witness> = lookup_impl_witness %tuple.type.989, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.79a: <witness> = lookup_impl_witness %tuple.type.989, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.60a: %Destroy.type = facet_value %tuple.type.989, (%SubobjectDestroy.lookup_impl_witness.d81, %DestroyImpl.lookup_impl_witness.79a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.dd9: <witness> = lookup_impl_witness %impl.elem0.7e9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.ec5: <witness> = lookup_impl_witness %impl.elem0.7e9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.513: <witness> = lookup_impl_witness %impl.elem0.7e9, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.994: %facet_type.130 = facet_value %impl.elem0.7e9, (%SubobjectDestroy.lookup_impl_witness.dd9, %DestroyImpl.lookup_impl_witness.ec5, %Copy.lookup_impl_witness.513) [symbolic]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.52a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d8b) [concrete]
// CHECK:STDOUT:   %OverloadValueType.Op.type.1d5244.2: type = fn_type @OverloadValueType.Op.2 [concrete]
// CHECK:STDOUT:   %OverloadValueType.Op.8c031c.2: %OverloadValueType.Op.type.1d5244.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.619: <witness> = custom_witness (%OverloadValueType.Op.8c031c.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.10b: %facet_type.130 = facet_value %OverloadValueType, (%custom_witness.0ab, %DestroyImpl.impl_witness.52a, %custom_witness.619) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.e64: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.10b> [concrete]
// CHECK:STDOUT:   %pattern_type.4b6: type = pattern_type %Iterate_where.type.e64 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.4b6 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.e64 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.3fd: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.patt.154: %pattern_type.3fd = ref_binding_pattern r [symbolic]
// CHECK:STDOUT:   %r.param_patt.a00: %pattern_type.3fd = var_param_pattern %r.patt.154 [symbolic]
// CHECK:STDOUT:   %_.patt.a10: %pattern_type.804 = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.f27: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.274: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.f27) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.56d: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.274) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.091: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.274) [symbolic]
// CHECK:STDOUT:   %.927: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.56d, %Iterate.facet.274 [symbolic]
// CHECK:STDOUT:   %impl.elem2.ef4: %.927 = impl_witness_access %Iterate.lookup_impl_witness.f27, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.3e0: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.f27, element1 [symbolic]
// CHECK:STDOUT:   %as_type.f0b: type = facet_access_type %impl.elem1.3e0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.2af: <specific function> = specific_impl_function %impl.elem2.ef4, @Iterate.WithSelf.NewCursor(%Iterate.facet.274) [symbolic]
// CHECK:STDOUT:   %.16f: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.091, %Iterate.facet.274 [symbolic]
// CHECK:STDOUT:   %impl.elem3.d12: %.16f = impl_witness_access %Iterate.lookup_impl_witness.f27, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.04a: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.10b) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b83: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.10b) [concrete]
// CHECK:STDOUT:   %Destroy.facet.675: %Destroy.type = facet_value %OverloadValueType, (%custom_witness.0ab, %DestroyImpl.impl_witness.52a) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.560: %Destroy.type = facet_value %DefaultOptionalStorage.04a, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.b83) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.a9c: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.10b) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.612: %OptionalStorage.type = facet_value %OverloadValueType, (%OptionalStorage.impl_witness.a9c) [concrete]
// CHECK:STDOUT:   %Optional.b9d: type = class_type @Optional, @Optional(%OptionalStorage.facet.612) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.4ee: <specific function> = specific_impl_function %impl.elem3.d12, @Iterate.WithSelf.Next(%Iterate.facet.274) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.bc7: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.612) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.b61: %Optional.HasValue.type.bc7 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.95f: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.612) [concrete]
// CHECK:STDOUT:   %Optional.Get.f7f: %Optional.Get.type.95f = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.d8b: <specific function> = specific_function %Optional.HasValue.b61, @Optional.HasValue(%OptionalStorage.facet.612) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.e28: <specific function> = specific_function %Optional.Get.f7f, @Optional.Get(%OptionalStorage.facet.612) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc27 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.802: %SubobjectDestroy.type = facet_value %Optional.b9d, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.4a8: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.802) [concrete]
// CHECK:STDOUT:   %Destroy.facet.8b9: %Destroy.type = facet_value %Optional.b9d, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.4a8) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c9f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e6d) [concrete]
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
// CHECK:STDOUT:   %facet_value.a8e: %CppRange_where.type.4d3 = facet_value %Range, (%custom_witness.a60, %DestroyImpl.impl_witness.c9f, %custom_witness.0ab, %DestroyImpl.impl_witness.52a, %custom_witness.619, %custom_witness.a60, %DestroyImpl.impl_witness.c9f, %custom_witness.708, %custom_witness.fd1, %custom_witness.a1e, %custom_witness.afd) [concrete]
// CHECK:STDOUT:   %tuple.type.e958: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.772: %SubobjectDestroy.type = facet_value %tuple.type.e958, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.200: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.772) [concrete]
// CHECK:STDOUT:   %Destroy.facet.98c: %Destroy.type = facet_value %tuple.type.e958, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.200) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.8e8: <witness> = impl_witness imports.%Iterate.impl_witness_table.080, @T.as_type.as.Iterate.impl(%facet_value.a8e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.13e: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.a8e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.6a0: %T.as_type.as.Iterate.impl.NewCursor.type.13e = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.124: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.a8e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.270: %T.as_type.as.Iterate.impl.Next.type.124 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.c8c: %Iterate_where.type.e64 = facet_value %Range, (%Iterate.impl_witness.8e8) [concrete]
// CHECK:STDOUT:   %r.patt.b9f: %pattern_type.23f = ref_binding_pattern r [concrete]
// CHECK:STDOUT:   %r.param_patt.466: %pattern_type.23f = var_param_pattern %r.patt.b9f [concrete]
// CHECK:STDOUT:   %Iterate.facet.88c: %Iterate.type = facet_value %Range, (%Iterate.impl_witness.8e8) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.60c: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.88c) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.0db: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.88c) [concrete]
// CHECK:STDOUT:   %.b07: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.60c, %Iterate.facet.88c [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.6a0, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.a8e) [concrete]
// CHECK:STDOUT:   %.21c: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.0db, %Iterate.facet.88c [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.270, @T.as_type.as.Iterate.impl.Next(%facet_value.a8e) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.9de: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.98c) [concrete]
// CHECK:STDOUT:   %complete_type.b2f: <witness> = complete_type_witness %tuple.type.e958 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .OverloadValueType = %OverloadValueType.decl
// CHECK:STDOUT:     .Range = %Range.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.35e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b3f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.243)]
// CHECK:STDOUT:   %Core.import_ref.c55: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.4ae) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.537)]
// CHECK:STDOUT:   %Core.import_ref.983: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.7d5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ce2)]
// CHECK:STDOUT:   %Core.import_ref.77c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.227) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.272)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.35e, %Core.import_ref.c55, %Core.import_ref.983, %Core.import_ref.77c, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.ff7: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.ff7), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.20e: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.a75) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.309)]
// CHECK:STDOUT:   %Core.import_ref.c76: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.134) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.438)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.080 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.20e, %Core.import_ref.c76), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %OverloadValueType.decl: type = class_decl @OverloadValueType [concrete = constants.%OverloadValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.29e: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.29e), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Range.decl: type = class_decl @Range [concrete = constants.%Range] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc25_17.2: %Iterate_where.type.e64) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc25_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.f27)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc25_83.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.274)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.56d)]
// CHECK:STDOUT:   %.loc27_37.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc27_37.20 (constants.%.927)]
// CHECK:STDOUT:   %impl.elem2.loc27_37.2: @TestIterate.%.loc27_37.20 (%.927) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc27_37.2 (constants.%impl.elem2.ef4)]
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.3: <specific function> = specific_impl_function %impl.elem2.loc27_37.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc27_37.3 (constants.%specific_impl_fn.2af)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.091)]
// CHECK:STDOUT:   %.loc27_37.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc27_37.21 (constants.%.16f)]
// CHECK:STDOUT:   %impl.elem3.loc27_37.2: @TestIterate.%.loc27_37.21 (%.16f) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc27_37.2 (constants.%impl.elem3.d12)]
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.4: <specific function> = specific_impl_function %impl.elem3.loc27_37.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc27_37.4 (constants.%specific_impl_fn.4ee)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: ref @TestIterate.%R.as_type.loc25_83.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %_.patt: %pattern_type.804 = value_binding_pattern _ [concrete = constants.%_.patt.a10]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: ref @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc27_37.1: @TestIterate.%.loc27_37.20 (%.927) = impl_witness_access constants.%Iterate.lookup_impl_witness.f27, element2 [symbolic = %impl.elem2.loc27_37.2 (constants.%impl.elem2.ef4)]
// CHECK:STDOUT:     %bound_method.loc27_37.1: <bound method> = bound_method %r.ref, %impl.elem2.loc27_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc27_37.1: <specific function> = specific_impl_function %impl.elem2.loc27_37.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.274) [symbolic = %specific_impl_fn.loc27_37.3 (constants.%specific_impl_fn.2af)]
// CHECK:STDOUT:     %bound_method.loc27_37.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc27_37.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.f0b) = var_storage invalid
// CHECK:STDOUT:     %.loc27_36.1: @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.f0b) to %var = call %bound_method.loc27_37.2(%.loc27_36.1)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc27_37.1: @TestIterate.%.loc27_37.21 (%.16f) = impl_witness_access constants.%Iterate.lookup_impl_witness.f27, element3 [symbolic = %impl.elem3.loc27_37.2 (constants.%impl.elem3.d12)]
// CHECK:STDOUT:     %bound_method.loc27_37.3: <bound method> = bound_method %r.ref, %impl.elem3.loc27_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc27_37.2: <specific function> = specific_impl_function %impl.elem3.loc27_37.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.274) [symbolic = %specific_impl_fn.loc27_37.4 (constants.%specific_impl_fn.4ee)]
// CHECK:STDOUT:     %bound_method.loc27_37.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc27_37.2
// CHECK:STDOUT:     %.loc27_37.1: ref %Optional.b9d = temporary_storage
// CHECK:STDOUT:     %.loc27_36.2: @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.b9d to %.loc27_37.1 = call %bound_method.loc27_37.4(%.loc27_36.2, %var)
// CHECK:STDOUT:     %.loc27_37.2: ref %Optional.b9d = temporary %.loc27_37.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc27_37.3: %Optional.HasValue.type.bc7 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.612) [concrete = constants.%Optional.HasValue.b61]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.bc7 = name_ref HasValue, %.loc27_37.3 [concrete = constants.%Optional.HasValue.b61]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc27_37.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.612) [concrete = constants.%Optional.HasValue.specific_fn.d8b]
// CHECK:STDOUT:     %bound_method.loc27_37.5: <bound method> = bound_method %.loc27_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc27_37.4: %Optional.b9d = acquire_value %.loc27_37.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc27_37.5(%.loc27_37.4)
// CHECK:STDOUT:     %.loc27_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc27_37.6: bool = converted %Optional.HasValue.call, %.loc27_37.5
// CHECK:STDOUT:     if %.loc27_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc27_37.7: %Optional.Get.type.95f = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.612) [concrete = constants.%Optional.Get.f7f]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.95f = name_ref Get, %.loc27_37.7 [concrete = constants.%Optional.Get.f7f]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc27_37.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.612) [concrete = constants.%Optional.Get.specific_fn.e28]
// CHECK:STDOUT:     %bound_method.loc27_37.6: <bound method> = bound_method %.loc27_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc27_37.8: ref %OverloadValueType = temporary_storage
// CHECK:STDOUT:     %.loc27_37.9: %Optional.b9d = acquire_value %.loc27_37.2
// CHECK:STDOUT:     %Optional.Get.call: init %OverloadValueType to %.loc27_37.8 = call %bound_method.loc27_37.6(%.loc27_37.9)
// CHECK:STDOUT:     %.loc27_37.10: ref %OverloadValueType = temporary %.loc27_37.8, %Optional.Get.call
// CHECK:STDOUT:     %.loc27_37.11: %OverloadValueType = acquire_value %.loc27_37.10
// CHECK:STDOUT:     %.loc27_14: type = splice_block %OverloadValueType.ref.loc27 [concrete = constants.%OverloadValueType] {
// CHECK:STDOUT:       %Cpp.ref.loc27: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %OverloadValueType.ref.loc27: type = name_ref OverloadValueType, imports.%OverloadValueType.decl [concrete = constants.%OverloadValueType]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %_: %OverloadValueType = wrapper_binding _, %.loc27_37.11
// CHECK:STDOUT:     %Destroy.facet.loc27_37.1: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.52a) [concrete = constants.%Destroy.facet.675]
// CHECK:STDOUT:     %.loc27_37.12: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc27_37.1 [concrete = constants.%Destroy.facet.675]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.2: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.52a) [concrete = constants.%Destroy.facet.675]
// CHECK:STDOUT:     %.loc27_37.13: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc27_37.2 [concrete = constants.%Destroy.facet.675]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc27_37.10)
// CHECK:STDOUT:     %Destroy.facet.loc27_37.3: %Destroy.type = facet_value constants.%Optional.b9d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.4a8) [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:     %.loc27_37.14: %Destroy.type = converted constants.%Optional.b9d, %Destroy.facet.loc27_37.3 [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.4: %Destroy.type = facet_value constants.%Optional.b9d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.4a8) [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:     %.loc27_37.15: %Destroy.type = converted constants.%Optional.b9d, %Destroy.facet.loc27_37.4 [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc27_37.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc27_37.5: %Destroy.type = facet_value constants.%Optional.b9d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.4a8) [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:     %.loc27_37.16: %Destroy.type = converted constants.%Optional.b9d, %Destroy.facet.loc27_37.5 [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.6: %Destroy.type = facet_value constants.%Optional.b9d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.4a8) [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:     %.loc27_37.17: %Destroy.type = converted constants.%Optional.b9d, %Destroy.facet.loc27_37.6 [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc27_37.2)
// CHECK:STDOUT:     %.loc27_37.18: %Destroy.type = converted constants.%as_type.f0b, constants.%impl.elem1.3e0 [symbolic = %impl.elem1 (constants.%impl.elem1.3e0)]
// CHECK:STDOUT:     %.loc27_37.19: %Destroy.type = converted constants.%as_type.f0b, constants.%impl.elem1.3e0 [symbolic = %impl.elem1 (constants.%impl.elem1.3e0)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27(%self.param: ref %Optional.b9d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc27_37.1: ref %DefaultOptionalStorage.04a = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc27_37.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.04a, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.b83) [concrete = constants.%Destroy.facet.560]
// CHECK:STDOUT:   %.loc27_37.2: %Destroy.type = converted constants.%DefaultOptionalStorage.04a, %Destroy.facet.loc27_37.1 [concrete = constants.%Destroy.facet.560]
// CHECK:STDOUT:   %Destroy.facet.loc27_37.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.04a, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.b83) [concrete = constants.%Destroy.facet.560]
// CHECK:STDOUT:   %.loc27_37.3: %Destroy.type = converted constants.%DefaultOptionalStorage.04a, %Destroy.facet.loc27_37.2 [concrete = constants.%Destroy.facet.560]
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
// CHECK:STDOUT:   %impl.elem2: %.b07 = impl_witness_access constants.%Iterate.impl_witness.8e8, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.6a0]
// CHECK:STDOUT:   %bound_method.loc37_37.1: <bound method> = bound_method %r.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc37_37.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.a8e) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc37_37.2: <bound method> = bound_method %r.ref, %specific_fn.loc37_37.1
// CHECK:STDOUT:   %var: ref %tuple.type.e958 = var_storage invalid
// CHECK:STDOUT:   %.loc37_36.1: %Range = acquire_value %r.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.e958 to %var = call %bound_method.loc37_37.2(%.loc37_36.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.21c = impl_witness_access constants.%Iterate.impl_witness.8e8, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.270]
// CHECK:STDOUT:   %bound_method.loc37_37.3: <bound method> = bound_method %r.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc37_37.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.a8e) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc37_37.4: <bound method> = bound_method %r.ref, %specific_fn.loc37_37.2
// CHECK:STDOUT:   %.loc37_37.1: ref %Optional.b9d = temporary_storage
// CHECK:STDOUT:   %.loc37_36.2: %Range = acquire_value %r.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.b9d to %.loc37_37.1 = call %bound_method.loc37_37.4(%.loc37_36.2, %var)
// CHECK:STDOUT:   %.loc37_37.2: ref %Optional.b9d = temporary %.loc37_37.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc37_37.3: %Optional.HasValue.type.bc7 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.612) [concrete = constants.%Optional.HasValue.b61]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.bc7 = name_ref HasValue, %.loc37_37.3 [concrete = constants.%Optional.HasValue.b61]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc37_37.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.612) [concrete = constants.%Optional.HasValue.specific_fn.d8b]
// CHECK:STDOUT:   %bound_method.loc37_37.5: <bound method> = bound_method %.loc37_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc37_37.4: %Optional.b9d = acquire_value %.loc37_37.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc37_37.5(%.loc37_37.4)
// CHECK:STDOUT:   %.loc37_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc37_37.6: bool = converted %Optional.HasValue.call, %.loc37_37.5
// CHECK:STDOUT:   if %.loc37_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc37_37.7: %Optional.Get.type.95f = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.612) [concrete = constants.%Optional.Get.f7f]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.95f = name_ref Get, %.loc37_37.7 [concrete = constants.%Optional.Get.f7f]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc37_37.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.612) [concrete = constants.%Optional.Get.specific_fn.e28]
// CHECK:STDOUT:   %bound_method.loc37_37.6: <bound method> = bound_method %.loc37_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc37_37.8: ref %OverloadValueType = temporary_storage
// CHECK:STDOUT:   %.loc37_37.9: %Optional.b9d = acquire_value %.loc37_37.2
// CHECK:STDOUT:   %Optional.Get.call: init %OverloadValueType to %.loc37_37.8 = call %bound_method.loc37_37.6(%.loc37_37.9)
// CHECK:STDOUT:   %.loc37_37.10: ref %OverloadValueType = temporary %.loc37_37.8, %Optional.Get.call
// CHECK:STDOUT:   %.loc37_37.11: %OverloadValueType = acquire_value %.loc37_37.10
// CHECK:STDOUT:   %.loc37_14: type = splice_block %OverloadValueType.ref [concrete = constants.%OverloadValueType] {
// CHECK:STDOUT:     %Cpp.ref.loc37: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %OverloadValueType.ref: type = name_ref OverloadValueType, imports.%OverloadValueType.decl [concrete = constants.%OverloadValueType]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_: %OverloadValueType = wrapper_binding _, %.loc37_37.11
// CHECK:STDOUT:   %Destroy.facet.loc37_37.1: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.52a) [concrete = constants.%Destroy.facet.675]
// CHECK:STDOUT:   %.loc37_37.12: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc37_37.1 [concrete = constants.%Destroy.facet.675]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.2: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.52a) [concrete = constants.%Destroy.facet.675]
// CHECK:STDOUT:   %.loc37_37.13: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc37_37.2 [concrete = constants.%Destroy.facet.675]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc37_37.10)
// CHECK:STDOUT:   %Destroy.facet.loc37_37.3: %Destroy.type = facet_value constants.%Optional.b9d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.4a8) [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:   %.loc37_37.14: %Destroy.type = converted constants.%Optional.b9d, %Destroy.facet.loc37_37.3 [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.4: %Destroy.type = facet_value constants.%Optional.b9d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.4a8) [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:   %.loc37_37.15: %Destroy.type = converted constants.%Optional.b9d, %Destroy.facet.loc37_37.4 [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc37_37.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc37_37.5: %Destroy.type = facet_value constants.%Optional.b9d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.4a8) [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:   %.loc37_37.16: %Destroy.type = converted constants.%Optional.b9d, %Destroy.facet.loc37_37.5 [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.6: %Destroy.type = facet_value constants.%Optional.b9d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.4a8) [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:   %.loc37_37.17: %Destroy.type = converted constants.%Optional.b9d, %Destroy.facet.loc37_37.6 [concrete = constants.%Destroy.facet.8b9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc37_37.2)
// CHECK:STDOUT:   %Destroy.facet.loc37_37.7: %Destroy.type = facet_value constants.%tuple.type.e958, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.200) [concrete = constants.%Destroy.facet.98c]
// CHECK:STDOUT:   %.loc37_37.18: %Destroy.type = converted constants.%tuple.type.e958, %Destroy.facet.loc37_37.7 [concrete = constants.%Destroy.facet.98c]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.8: %Destroy.type = facet_value constants.%tuple.type.e958, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.200) [concrete = constants.%Destroy.facet.98c]
// CHECK:STDOUT:   %.loc37_37.19: %Destroy.type = converted constants.%tuple.type.e958, %Destroy.facet.loc37_37.8 [concrete = constants.%Destroy.facet.98c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc25_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc25_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc25_83.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.3fd
// CHECK:STDOUT:   %r.patt.loc25_81.2 => constants.%r.patt.154
// CHECK:STDOUT:   %r.param_patt.loc25_76.2 => constants.%r.param_patt.a00
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.c8c) {
// CHECK:STDOUT:   %R.patt.loc25_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc25_17.1 => constants.%facet_value.c8c
// CHECK:STDOUT:   %R.as_type.loc25_83.1 => constants.%Range
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.23f
// CHECK:STDOUT:   %r.patt.loc25_81.2 => constants.%r.patt.b9f
// CHECK:STDOUT:   %r.param_patt.loc25_76.2 => constants.%r.param_patt.466
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc25 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.8e8
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.88c
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.60c
// CHECK:STDOUT:   %.loc27_37.20 => constants.%.b07
// CHECK:STDOUT:   %impl.elem2.loc27_37.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.6a0
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.98c
// CHECK:STDOUT:   %as_type => constants.%tuple.type.e958
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.b2f
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.0db
// CHECK:STDOUT:   %.loc27_37.21 => constants.%.21c
// CHECK:STDOUT:   %impl.elem3.loc27_37.2 => constants.%T.as_type.as.Iterate.impl.Next.270
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.5 => constants.%SelfDestruct.specific_fn.9de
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
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.b0f: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.fb7: %Optional.Get.type.b0f = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.410: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.990: %Optional.HasValue.type.410 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.227: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.272: %T.as_type.as.OptionalStorage.impl.Get.type.227 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.7d5: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ce2: %T.as_type.as.OptionalStorage.impl.Has.type.7d5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.4ae: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.537: %T.as_type.as.OptionalStorage.impl.Some.type.4ae = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b3f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.243: %T.as_type.as.OptionalStorage.impl.None.type.b3f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.8f8: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.134: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.438: %T.as_type.as.Iterate.impl.Next.type.134 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.a75: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.309: %T.as_type.as.Iterate.impl.NewCursor.type.a75 = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.e28: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.989: type = tuple_type (%impl.elem0.8d9, %impl.elem1.e28) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.d81: <witness> = lookup_impl_witness %tuple.type.989, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.79a: <witness> = lookup_impl_witness %tuple.type.989, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.60a: %Destroy.type = facet_value %tuple.type.989, (%SubobjectDestroy.lookup_impl_witness.d81, %DestroyImpl.lookup_impl_witness.79a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.dd9: <witness> = lookup_impl_witness %impl.elem0.7e9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.ec5: <witness> = lookup_impl_witness %impl.elem0.7e9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.513: <witness> = lookup_impl_witness %impl.elem0.7e9, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.994: %facet_type.130 = facet_value %impl.elem0.7e9, (%SubobjectDestroy.lookup_impl_witness.dd9, %DestroyImpl.lookup_impl_witness.ec5, %Copy.lookup_impl_witness.513) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %f64.761: type = class_type @Float, @Float(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.667: type = pattern_type %f64.761 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc20_53.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f67: %SubobjectDestroy.type = facet_value %f64.761, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f5d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f67) [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.type.4c0: type = fn_type @Float.as.Copy.impl.Op, @Float.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.e7a: %Float.as.Copy.impl.Op.type.4c0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.00c: <witness> = impl_witness imports.%Copy.impl_witness_table.721, @Float.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.40f: %facet_type.130 = facet_value %f64.761, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.f5d, %Copy.impl_witness.00c) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.785: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.40f> [concrete]
// CHECK:STDOUT:   %pattern_type.bd3: type = pattern_type %Iterate_where.type.785 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.bd3 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.785 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.e35: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.e40: %pattern_type.e35 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.b0b: %pattern_type.e35 = wrapper_binding_pattern r, %r.param_patt.e40 [symbolic]
// CHECK:STDOUT:   %i.patt.f52: %pattern_type.667 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.2fa: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.685: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.2fa) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.bfa: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.685) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.a3e: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.685) [symbolic]
// CHECK:STDOUT:   %.cb2: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.bfa, %Iterate.facet.685 [symbolic]
// CHECK:STDOUT:   %impl.elem2.c8c: %.cb2 = impl_witness_access %Iterate.lookup_impl_witness.2fa, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.80a: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.2fa, element1 [symbolic]
// CHECK:STDOUT:   %as_type.c79: type = facet_access_type %impl.elem1.80a [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.ce0: <specific function> = specific_impl_function %impl.elem2.c8c, @Iterate.WithSelf.NewCursor(%Iterate.facet.685) [symbolic]
// CHECK:STDOUT:   %.250: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.a3e, %Iterate.facet.685 [symbolic]
// CHECK:STDOUT:   %impl.elem3.383: %.250 = impl_witness_access %Iterate.lookup_impl_witness.2fa, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.17f: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.40f) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0b7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.40f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.794: %Destroy.type = facet_value %DefaultOptionalStorage.17f, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.0b7) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.71e: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.40f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.7ea: %OptionalStorage.type = facet_value %f64.761, (%OptionalStorage.impl_witness.71e) [concrete]
// CHECK:STDOUT:   %Optional.462: type = class_type @Optional, @Optional(%OptionalStorage.facet.7ea) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.663: <specific function> = specific_impl_function %impl.elem3.383, @Iterate.WithSelf.Next(%Iterate.facet.685) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.55b: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.7ea) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.c25: %Optional.HasValue.type.55b = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.0d8: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.7ea) [concrete]
// CHECK:STDOUT:   %Optional.Get.7c7: %Optional.Get.type.0d8 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.f12: <specific function> = specific_function %Optional.HasValue.c25, @Optional.HasValue(%OptionalStorage.facet.7ea) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.6fe: <specific function> = specific_function %Optional.Get.7c7, @Optional.Get(%OptionalStorage.facet.7ea) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.008: type = facet_type <@AddAssignWith, @AddAssignWith(%f64.761)> [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.a19: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.7e7(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.da8: %Float.as.AddAssignWith.impl.Op.type.a19 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.60a: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.16b, @Float.as.AddAssignWith.impl.7e7(%int_64) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.999: %AddAssignWith.type.008 = facet_value %f64.761, (%AddAssignWith.impl_witness.60a) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.8fa: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%f64.761, %AddAssignWith.facet.999) [concrete]
// CHECK:STDOUT:   %.826: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.8fa, %AddAssignWith.facet.999 [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.093: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.7e7(%int_64) [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.650: %Float.as.AddAssignWith.impl.Op.type.093 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.specific_fn.1b4: <specific function> = specific_function %Float.as.AddAssignWith.impl.Op.650, @Float.as.AddAssignWith.impl.Op.1(%int_64) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3d4: %SubobjectDestroy.type = facet_value %Optional.462, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e10: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.3d4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.bd8: %Destroy.type = facet_value %Optional.462, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.e10) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.916: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a7c) [concrete]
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
// CHECK:STDOUT:   %facet_value.346: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.8ef, %DestroyImpl.impl_witness.916, %custom_witness.d60edf.4, %DestroyImpl.impl_witness.f5d, %Copy.impl_witness.00c, %custom_witness.8ef, %DestroyImpl.impl_witness.916, %custom_witness.ed3, %custom_witness.3a7, %custom_witness.499, %custom_witness.15b) [concrete]
// CHECK:STDOUT:   %tuple.type.cb0: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cc6: %SubobjectDestroy.type = facet_value %tuple.type.cb0, (%custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.fa7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cc6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.5fb: %Destroy.type = facet_value %tuple.type.cb0, (%custom_witness.d60edf.11, %DestroyImpl.impl_witness.fa7) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.c36: <witness> = impl_witness imports.%Iterate.impl_witness_table.080, @T.as_type.as.Iterate.impl(%facet_value.346) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.6e3: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.346) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.4fd: %T.as_type.as.Iterate.impl.NewCursor.type.6e3 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.f58: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.346) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.6be: %T.as_type.as.Iterate.impl.Next.type.f58 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.082: %Iterate_where.type.785 = facet_value %ConstRange, (%Iterate.impl_witness.c36) [concrete]
// CHECK:STDOUT:   %r.param_patt.a73: %pattern_type.025 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.0b5: %pattern_type.025 = wrapper_binding_pattern r, %r.param_patt.a73 [concrete]
// CHECK:STDOUT:   %Iterate.facet.d2a: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.c36) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.4c8: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.d2a) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.f62: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.d2a) [concrete]
// CHECK:STDOUT:   %.8766: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.4c8, %Iterate.facet.d2a [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.4fd, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.346) [concrete]
// CHECK:STDOUT:   %.35c: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.f62, %Iterate.facet.d2a [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.6be, @T.as_type.as.Iterate.impl.Next(%facet_value.346) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.a62: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.5fb) [concrete]
// CHECK:STDOUT:   %complete_type.e83: <witness> = complete_type_witness %tuple.type.cb0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.35e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b3f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.243)]
// CHECK:STDOUT:   %Core.import_ref.c55: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.4ae) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.537)]
// CHECK:STDOUT:   %Core.import_ref.983: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.7d5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ce2)]
// CHECK:STDOUT:   %Core.import_ref.77c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.227) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.272)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.35e, %Core.import_ref.c55, %Core.import_ref.983, %Core.import_ref.77c, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.ff7: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.ff7), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.20e: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.a75) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.309)]
// CHECK:STDOUT:   %Core.import_ref.c7617: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.134) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.438)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.080 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.20e, %Core.import_ref.c7617), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.faa: @Float.as.Copy.impl.%Float.as.Copy.impl.Op.type (%Float.as.Copy.impl.Op.type.4c0) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.Copy.impl.%Float.as.Copy.impl.Op (constants.%Float.as.Copy.impl.Op.e7a)]
// CHECK:STDOUT:   %Copy.impl_witness_table.721 = impl_witness_table (%Core.import_ref.faa), @Float.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.29e: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.29e), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.1ca: @Float.as.AddAssignWith.impl.7e7.%Float.as.AddAssignWith.impl.Op.type (%Float.as.AddAssignWith.impl.Op.type.a19) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.AddAssignWith.impl.7e7.%Float.as.AddAssignWith.impl.Op (constants.%Float.as.AddAssignWith.impl.Op.da8)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.16b = impl_witness_table (%Core.import_ref.1ca), @Float.as.AddAssignWith.impl.7e7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc20_17.2: %Iterate_where.type.785) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc20_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.2fa)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc20_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.685)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.bfa)]
// CHECK:STDOUT:   %.loc24_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc24_19.17 (constants.%.cb2)]
// CHECK:STDOUT:   %impl.elem2.loc24_19.2: @TestIterate.%.loc24_19.17 (%.cb2) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc24_19.2 (constants.%impl.elem2.c8c)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.3: <specific function> = specific_impl_function %impl.elem2.loc24_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc24_19.3 (constants.%specific_impl_fn.ce0)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.a3e)]
// CHECK:STDOUT:   %.loc24_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc24_19.18 (constants.%.250)]
// CHECK:STDOUT:   %impl.elem3.loc24_19.2: @TestIterate.%.loc24_19.18 (%.250) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc24_19.2 (constants.%impl.elem3.383)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.4: <specific function> = specific_impl_function %impl.elem3.loc24_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc24_19.4 (constants.%specific_impl_fn.663)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc20_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc20_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc24_19.1: @TestIterate.%.loc24_19.17 (%.cb2) = impl_witness_access constants.%Iterate.lookup_impl_witness.2fa, element2 [symbolic = %impl.elem2.loc24_19.2 (constants.%impl.elem2.c8c)]
// CHECK:STDOUT:     %bound_method.loc24_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc24_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_19.1: <specific function> = specific_impl_function %impl.elem2.loc24_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.685) [symbolic = %specific_impl_fn.loc24_19.3 (constants.%specific_impl_fn.ce0)]
// CHECK:STDOUT:     %bound_method.loc24_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc24_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.c79) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.c79) to %var = call %bound_method.loc24_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc24_19.1: @TestIterate.%.loc24_19.18 (%.250) = impl_witness_access constants.%Iterate.lookup_impl_witness.2fa, element3 [symbolic = %impl.elem3.loc24_19.2 (constants.%impl.elem3.383)]
// CHECK:STDOUT:     %bound_method.loc24_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc24_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_19.2: <specific function> = specific_impl_function %impl.elem3.loc24_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.685) [symbolic = %specific_impl_fn.loc24_19.4 (constants.%specific_impl_fn.663)]
// CHECK:STDOUT:     %bound_method.loc24_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc24_19.2
// CHECK:STDOUT:     %.loc24_19.1: ref %Optional.462 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.462 to %.loc24_19.1 = call %bound_method.loc24_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc24_19.2: ref %Optional.462 = temporary %.loc24_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc24_19.3: %Optional.HasValue.type.55b = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.HasValue.c25]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.55b = name_ref HasValue, %.loc24_19.3 [concrete = constants.%Optional.HasValue.c25]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc24_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.HasValue.specific_fn.f12]
// CHECK:STDOUT:     %bound_method.loc24_19.5: <bound method> = bound_method %.loc24_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc24_19.4: %Optional.462 = acquire_value %.loc24_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc24_19.5(%.loc24_19.4)
// CHECK:STDOUT:     %.loc24_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc24_19.6: bool = converted %Optional.HasValue.call, %.loc24_19.5
// CHECK:STDOUT:     if %.loc24_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc24_19.7: %Optional.Get.type.0d8 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.Get.7c7]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.0d8 = name_ref Get, %.loc24_19.7 [concrete = constants.%Optional.Get.7c7]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc24_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.Get.specific_fn.6fe]
// CHECK:STDOUT:     %bound_method.loc24_19.6: <bound method> = bound_method %.loc24_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc24_19.8: %Optional.462 = acquire_value %.loc24_19.2
// CHECK:STDOUT:     %Optional.Get.call: init %f64.761 = call %bound_method.loc24_19.6(%.loc24_19.8)
// CHECK:STDOUT:     %.loc24_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc24_19.10: %f64.761 = converted %Optional.Get.call, %.loc24_19.9
// CHECK:STDOUT:     %f64.loc24: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:     %i: %f64.761 = wrapper_binding i, %.loc24_19.10
// CHECK:STDOUT:     %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:     %impl.elem0.loc25: %.826 = impl_witness_access constants.%AddAssignWith.impl_witness.60a, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.650]
// CHECK:STDOUT:     %bound_method.loc25_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc25
// CHECK:STDOUT:     %specific_fn.loc25: <specific function> = specific_function %impl.elem0.loc25, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.1b4]
// CHECK:STDOUT:     %bound_method.loc25_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc25
// CHECK:STDOUT:     %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc25_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:     %Destroy.facet.loc24_19.1: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %.loc24_19.11: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc24_19.1 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %Destroy.facet.loc24_19.2: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %.loc24_19.12: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc24_19.2 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc24_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc24_19.3: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %.loc24_19.13: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc24_19.3 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %Destroy.facet.loc24_19.4: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %.loc24_19.14: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc24_19.4 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc24_19.2)
// CHECK:STDOUT:     %.loc24_19.15: %Destroy.type = converted constants.%as_type.c79, constants.%impl.elem1.80a [symbolic = %impl.elem1 (constants.%impl.elem1.80a)]
// CHECK:STDOUT:     %.loc24_19.16: %Destroy.type = converted constants.%as_type.c79, constants.%impl.elem1.80a [symbolic = %impl.elem1 (constants.%impl.elem1.80a)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24(%self.param: ref %Optional.462) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc24_19.1: ref %DefaultOptionalStorage.17f = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc24_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.17f, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.0b7) [concrete = constants.%Destroy.facet.794]
// CHECK:STDOUT:   %.loc24_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.17f, %Destroy.facet.loc24_19.1 [concrete = constants.%Destroy.facet.794]
// CHECK:STDOUT:   %Destroy.facet.loc24_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.17f, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.0b7) [concrete = constants.%Destroy.facet.794]
// CHECK:STDOUT:   %.loc24_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.17f, %Destroy.facet.loc24_19.2 [concrete = constants.%Destroy.facet.794]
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
// CHECK:STDOUT:   %impl.elem2: %.8766 = impl_witness_access constants.%Iterate.impl_witness.c36, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.4fd]
// CHECK:STDOUT:   %bound_method.loc38_19.1: <bound method> = bound_method %c.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc38_19.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.346) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc38_19.2: <bound method> = bound_method %c.ref, %specific_fn.loc38_19.1
// CHECK:STDOUT:   %var: ref %tuple.type.cb0 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.cb0 to %var = call %bound_method.loc38_19.2(%c.ref)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.35c = impl_witness_access constants.%Iterate.impl_witness.c36, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.6be]
// CHECK:STDOUT:   %bound_method.loc38_19.3: <bound method> = bound_method %c.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc38_19.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.346) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc38_19.4: <bound method> = bound_method %c.ref, %specific_fn.loc38_19.2
// CHECK:STDOUT:   %.loc38_19.1: ref %Optional.462 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.462 to %.loc38_19.1 = call %bound_method.loc38_19.4(%c.ref, %var)
// CHECK:STDOUT:   %.loc38_19.2: ref %Optional.462 = temporary %.loc38_19.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc38_19.3: %Optional.HasValue.type.55b = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.HasValue.c25]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.55b = name_ref HasValue, %.loc38_19.3 [concrete = constants.%Optional.HasValue.c25]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc38_19.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.HasValue.specific_fn.f12]
// CHECK:STDOUT:   %bound_method.loc38_19.5: <bound method> = bound_method %.loc38_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc38_19.4: %Optional.462 = acquire_value %.loc38_19.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc38_19.5(%.loc38_19.4)
// CHECK:STDOUT:   %.loc38_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc38_19.6: bool = converted %Optional.HasValue.call, %.loc38_19.5
// CHECK:STDOUT:   if %.loc38_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc38_19.7: %Optional.Get.type.0d8 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.Get.7c7]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.0d8 = name_ref Get, %.loc38_19.7 [concrete = constants.%Optional.Get.7c7]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc38_19.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.Get.specific_fn.6fe]
// CHECK:STDOUT:   %bound_method.loc38_19.6: <bound method> = bound_method %.loc38_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc38_19.8: %Optional.462 = acquire_value %.loc38_19.2
// CHECK:STDOUT:   %Optional.Get.call: init %f64.761 = call %bound_method.loc38_19.6(%.loc38_19.8)
// CHECK:STDOUT:   %.loc38_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:   %.loc38_19.10: %f64.761 = converted %Optional.Get.call, %.loc38_19.9
// CHECK:STDOUT:   %f64.loc38: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:   %i: %f64.761 = wrapper_binding i, %.loc38_19.10
// CHECK:STDOUT:   %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:   %impl.elem0.loc39: %.826 = impl_witness_access constants.%AddAssignWith.impl_witness.60a, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.650]
// CHECK:STDOUT:   %bound_method.loc39_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc39
// CHECK:STDOUT:   %specific_fn.loc39: <specific function> = specific_function %impl.elem0.loc39, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.1b4]
// CHECK:STDOUT:   %bound_method.loc39_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc39
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc39_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:   %Destroy.facet.loc38_19.1: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %.loc38_19.11: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc38_19.1 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.2: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %.loc38_19.12: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc38_19.2 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc38_19.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc38_19.3: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %.loc38_19.13: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc38_19.3 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.4: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %.loc38_19.14: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc38_19.4 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc38_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc38_19.5: %Destroy.type = facet_value constants.%tuple.type.cb0, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.fa7) [concrete = constants.%Destroy.facet.5fb]
// CHECK:STDOUT:   %.loc38_19.15: %Destroy.type = converted constants.%tuple.type.cb0, %Destroy.facet.loc38_19.5 [concrete = constants.%Destroy.facet.5fb]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.6: %Destroy.type = facet_value constants.%tuple.type.cb0, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.fa7) [concrete = constants.%Destroy.facet.5fb]
// CHECK:STDOUT:   %.loc38_19.16: %Destroy.type = converted constants.%tuple.type.cb0, %Destroy.facet.loc38_19.6 [concrete = constants.%Destroy.facet.5fb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc20_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc20_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc20_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e35
// CHECK:STDOUT:   %r.param_patt.loc20_59.2 => constants.%r.param_patt.e40
// CHECK:STDOUT:   %r.patt.loc20_59.2 => constants.%r.patt.b0b
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.082) {
// CHECK:STDOUT:   %R.patt.loc20_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc20_17.1 => constants.%facet_value.082
// CHECK:STDOUT:   %R.as_type.loc20_61.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.025
// CHECK:STDOUT:   %r.param_patt.loc20_59.2 => constants.%r.param_patt.a73
// CHECK:STDOUT:   %r.patt.loc20_59.2 => constants.%r.patt.0b5
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc20 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.c36
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.d2a
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.4c8
// CHECK:STDOUT:   %.loc24_19.17 => constants.%.8766
// CHECK:STDOUT:   %impl.elem2.loc24_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.4fd
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.5fb
// CHECK:STDOUT:   %as_type => constants.%tuple.type.cb0
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.e83
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.f62
// CHECK:STDOUT:   %.loc24_19.18 => constants.%.35c
// CHECK:STDOUT:   %impl.elem3.loc24_19.2 => constants.%T.as_type.as.Iterate.impl.Next.6be
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.a62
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
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.b0f: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.fb7: %Optional.Get.type.b0f = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.410: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.990: %Optional.HasValue.type.410 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.227: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.272: %T.as_type.as.OptionalStorage.impl.Get.type.227 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.7d5: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ce2: %T.as_type.as.OptionalStorage.impl.Has.type.7d5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.4ae: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.537: %T.as_type.as.OptionalStorage.impl.Some.type.4ae = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b3f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.243: %T.as_type.as.OptionalStorage.impl.None.type.b3f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.8f8: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.134: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.438: %T.as_type.as.Iterate.impl.Next.type.134 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.a75: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.309: %T.as_type.as.Iterate.impl.NewCursor.type.a75 = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.e28: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.989: type = tuple_type (%impl.elem0.8d9, %impl.elem1.e28) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.d81: <witness> = lookup_impl_witness %tuple.type.989, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.79a: <witness> = lookup_impl_witness %tuple.type.989, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.60a: %Destroy.type = facet_value %tuple.type.989, (%SubobjectDestroy.lookup_impl_witness.d81, %DestroyImpl.lookup_impl_witness.79a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.dd9: <witness> = lookup_impl_witness %impl.elem0.7e9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.ec5: <witness> = lookup_impl_witness %impl.elem0.7e9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.513: <witness> = lookup_impl_witness %impl.elem0.7e9, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.994: %facet_type.130 = facet_value %impl.elem0.7e9, (%SubobjectDestroy.lookup_impl_witness.dd9, %DestroyImpl.lookup_impl_witness.ec5, %Copy.lookup_impl_witness.513) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %f64.761: type = class_type @Float, @Float(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.667: type = pattern_type %f64.761 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc64_53.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f67: %SubobjectDestroy.type = facet_value %f64.761, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f5d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f67) [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.type.4c0: type = fn_type @Float.as.Copy.impl.Op, @Float.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.e7a: %Float.as.Copy.impl.Op.type.4c0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.00c: <witness> = impl_witness imports.%Copy.impl_witness_table.721, @Float.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.40f: %facet_type.130 = facet_value %f64.761, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.f5d, %Copy.impl_witness.00c) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.785: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.40f> [concrete]
// CHECK:STDOUT:   %pattern_type.bd3: type = pattern_type %Iterate_where.type.785 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.bd3 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.785 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.e35: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.e40: %pattern_type.e35 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.b0b: %pattern_type.e35 = wrapper_binding_pattern r, %r.param_patt.e40 [symbolic]
// CHECK:STDOUT:   %i.patt.f52: %pattern_type.667 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.2fa: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.685: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.2fa) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.bfa: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.685) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.a3e: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.685) [symbolic]
// CHECK:STDOUT:   %.cb2: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.bfa, %Iterate.facet.685 [symbolic]
// CHECK:STDOUT:   %impl.elem2.c8c: %.cb2 = impl_witness_access %Iterate.lookup_impl_witness.2fa, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.80a: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.2fa, element1 [symbolic]
// CHECK:STDOUT:   %as_type.c79: type = facet_access_type %impl.elem1.80a [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.ce0: <specific function> = specific_impl_function %impl.elem2.c8c, @Iterate.WithSelf.NewCursor(%Iterate.facet.685) [symbolic]
// CHECK:STDOUT:   %.250: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.a3e, %Iterate.facet.685 [symbolic]
// CHECK:STDOUT:   %impl.elem3.383: %.250 = impl_witness_access %Iterate.lookup_impl_witness.2fa, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.17f: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.40f) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0b7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.40f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.794: %Destroy.type = facet_value %DefaultOptionalStorage.17f, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.0b7) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.71e: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.40f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.7ea: %OptionalStorage.type = facet_value %f64.761, (%OptionalStorage.impl_witness.71e) [concrete]
// CHECK:STDOUT:   %Optional.462: type = class_type @Optional, @Optional(%OptionalStorage.facet.7ea) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.663: <specific function> = specific_impl_function %impl.elem3.383, @Iterate.WithSelf.Next(%Iterate.facet.685) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.55b: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.7ea) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.c25: %Optional.HasValue.type.55b = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.0d8: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.7ea) [concrete]
// CHECK:STDOUT:   %Optional.Get.7c7: %Optional.Get.type.0d8 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.f12: <specific function> = specific_function %Optional.HasValue.c25, @Optional.HasValue(%OptionalStorage.facet.7ea) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.6fe: <specific function> = specific_function %Optional.Get.7c7, @Optional.Get(%OptionalStorage.facet.7ea) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.008: type = facet_type <@AddAssignWith, @AddAssignWith(%f64.761)> [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.a19: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.7e7(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.da8: %Float.as.AddAssignWith.impl.Op.type.a19 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.60a: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.16b, @Float.as.AddAssignWith.impl.7e7(%int_64) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.999: %AddAssignWith.type.008 = facet_value %f64.761, (%AddAssignWith.impl_witness.60a) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.8fa: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%f64.761, %AddAssignWith.facet.999) [concrete]
// CHECK:STDOUT:   %.826: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.8fa, %AddAssignWith.facet.999 [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.093: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.7e7(%int_64) [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.650: %Float.as.AddAssignWith.impl.Op.type.093 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.specific_fn.1b4: <specific function> = specific_function %Float.as.AddAssignWith.impl.Op.650, @Float.as.AddAssignWith.impl.Op.1(%int_64) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc68 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3d4: %SubobjectDestroy.type = facet_value %Optional.462, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e10: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.3d4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.bd8: %Destroy.type = facet_value %Optional.462, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.e10) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.7f2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.211) [concrete]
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
// CHECK:STDOUT:   %facet_value.bf8: %CppRange_where.type.4d3 = facet_value %MutableRange, (%custom_witness.49f, %DestroyImpl.impl_witness.7f2, %custom_witness.d60edf.4, %DestroyImpl.impl_witness.f5d, %Copy.impl_witness.00c, %custom_witness.49f, %DestroyImpl.impl_witness.7f2, %custom_witness.8bc, %custom_witness.b81, %custom_witness.b6f, %custom_witness.526) [concrete]
// CHECK:STDOUT:   %tuple.type.edd: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a56: %SubobjectDestroy.type = facet_value %tuple.type.edd, (%custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.326: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a56) [concrete]
// CHECK:STDOUT:   %Destroy.facet.aa6: %Destroy.type = facet_value %tuple.type.edd, (%custom_witness.d60edf.11, %DestroyImpl.impl_witness.326) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.2d2: <witness> = impl_witness imports.%Iterate.impl_witness_table.080, @T.as_type.as.Iterate.impl(%facet_value.bf8) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.e40: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.bf8) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.b33: %T.as_type.as.Iterate.impl.NewCursor.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.b11: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.bf8) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.0be: %T.as_type.as.Iterate.impl.Next.type.b11 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.04f: %Iterate_where.type.785 = facet_value %MutableRange, (%Iterate.impl_witness.2d2) [concrete]
// CHECK:STDOUT:   %r.param_patt.aeb: %pattern_type.992 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.892: %pattern_type.992 = wrapper_binding_pattern r, %r.param_patt.aeb [concrete]
// CHECK:STDOUT:   %Iterate.facet.21f: %Iterate.type = facet_value %MutableRange, (%Iterate.impl_witness.2d2) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.d74: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.21f) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.5fa: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.21f) [concrete]
// CHECK:STDOUT:   %.8b3: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.d74, %Iterate.facet.21f [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.b33, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.bf8) [concrete]
// CHECK:STDOUT:   %.f7f: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.5fa, %Iterate.facet.21f [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.0be, @T.as_type.as.Iterate.impl.Next(%facet_value.bf8) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.e8a: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.aa6) [concrete]
// CHECK:STDOUT:   %complete_type.2cb: <witness> = complete_type_witness %tuple.type.edd [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.35e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b3f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.243)]
// CHECK:STDOUT:   %Core.import_ref.c55: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.4ae) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.537)]
// CHECK:STDOUT:   %Core.import_ref.983: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.7d5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ce2)]
// CHECK:STDOUT:   %Core.import_ref.77c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.227) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.272)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.35e, %Core.import_ref.c55, %Core.import_ref.983, %Core.import_ref.77c, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.ff7: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.ff7), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.20e: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.a75) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.309)]
// CHECK:STDOUT:   %Core.import_ref.c7617: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.134) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.438)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.080 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.20e, %Core.import_ref.c7617), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.faa: @Float.as.Copy.impl.%Float.as.Copy.impl.Op.type (%Float.as.Copy.impl.Op.type.4c0) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.Copy.impl.%Float.as.Copy.impl.Op (constants.%Float.as.Copy.impl.Op.e7a)]
// CHECK:STDOUT:   %Copy.impl_witness_table.721 = impl_witness_table (%Core.import_ref.faa), @Float.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.29e: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.29e), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.1ca: @Float.as.AddAssignWith.impl.7e7.%Float.as.AddAssignWith.impl.Op.type (%Float.as.AddAssignWith.impl.Op.type.a19) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.AddAssignWith.impl.7e7.%Float.as.AddAssignWith.impl.Op (constants.%Float.as.AddAssignWith.impl.Op.da8)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.16b = impl_witness_table (%Core.import_ref.1ca), @Float.as.AddAssignWith.impl.7e7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc64_17.2: %Iterate_where.type.785) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc64_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.2fa)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc64_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.685)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.bfa)]
// CHECK:STDOUT:   %.loc68_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc68_19.17 (constants.%.cb2)]
// CHECK:STDOUT:   %impl.elem2.loc68_19.2: @TestIterate.%.loc68_19.17 (%.cb2) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc68_19.2 (constants.%impl.elem2.c8c)]
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.3: <specific function> = specific_impl_function %impl.elem2.loc68_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc68_19.3 (constants.%specific_impl_fn.ce0)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.a3e)]
// CHECK:STDOUT:   %.loc68_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc68_19.18 (constants.%.250)]
// CHECK:STDOUT:   %impl.elem3.loc68_19.2: @TestIterate.%.loc68_19.18 (%.250) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc68_19.2 (constants.%impl.elem3.383)]
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.4: <specific function> = specific_impl_function %impl.elem3.loc68_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc68_19.4 (constants.%specific_impl_fn.663)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc64_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc64_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc68_19.1: @TestIterate.%.loc68_19.17 (%.cb2) = impl_witness_access constants.%Iterate.lookup_impl_witness.2fa, element2 [symbolic = %impl.elem2.loc68_19.2 (constants.%impl.elem2.c8c)]
// CHECK:STDOUT:     %bound_method.loc68_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc68_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc68_19.1: <specific function> = specific_impl_function %impl.elem2.loc68_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.685) [symbolic = %specific_impl_fn.loc68_19.3 (constants.%specific_impl_fn.ce0)]
// CHECK:STDOUT:     %bound_method.loc68_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc68_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.c79) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.c79) to %var = call %bound_method.loc68_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc68_19.1: @TestIterate.%.loc68_19.18 (%.250) = impl_witness_access constants.%Iterate.lookup_impl_witness.2fa, element3 [symbolic = %impl.elem3.loc68_19.2 (constants.%impl.elem3.383)]
// CHECK:STDOUT:     %bound_method.loc68_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc68_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc68_19.2: <specific function> = specific_impl_function %impl.elem3.loc68_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.685) [symbolic = %specific_impl_fn.loc68_19.4 (constants.%specific_impl_fn.663)]
// CHECK:STDOUT:     %bound_method.loc68_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc68_19.2
// CHECK:STDOUT:     %.loc68_19.1: ref %Optional.462 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.462 to %.loc68_19.1 = call %bound_method.loc68_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc68_19.2: ref %Optional.462 = temporary %.loc68_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc68_19.3: %Optional.HasValue.type.55b = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.HasValue.c25]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.55b = name_ref HasValue, %.loc68_19.3 [concrete = constants.%Optional.HasValue.c25]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc68_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.HasValue.specific_fn.f12]
// CHECK:STDOUT:     %bound_method.loc68_19.5: <bound method> = bound_method %.loc68_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc68_19.4: %Optional.462 = acquire_value %.loc68_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc68_19.5(%.loc68_19.4)
// CHECK:STDOUT:     %.loc68_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc68_19.6: bool = converted %Optional.HasValue.call, %.loc68_19.5
// CHECK:STDOUT:     if %.loc68_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc68_19.7: %Optional.Get.type.0d8 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.Get.7c7]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.0d8 = name_ref Get, %.loc68_19.7 [concrete = constants.%Optional.Get.7c7]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc68_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.Get.specific_fn.6fe]
// CHECK:STDOUT:     %bound_method.loc68_19.6: <bound method> = bound_method %.loc68_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc68_19.8: %Optional.462 = acquire_value %.loc68_19.2
// CHECK:STDOUT:     %Optional.Get.call: init %f64.761 = call %bound_method.loc68_19.6(%.loc68_19.8)
// CHECK:STDOUT:     %.loc68_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc68_19.10: %f64.761 = converted %Optional.Get.call, %.loc68_19.9
// CHECK:STDOUT:     %f64.loc68: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:     %i: %f64.761 = wrapper_binding i, %.loc68_19.10
// CHECK:STDOUT:     %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:     %impl.elem0.loc69: %.826 = impl_witness_access constants.%AddAssignWith.impl_witness.60a, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.650]
// CHECK:STDOUT:     %bound_method.loc69_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc69
// CHECK:STDOUT:     %specific_fn.loc69: <specific function> = specific_function %impl.elem0.loc69, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.1b4]
// CHECK:STDOUT:     %bound_method.loc69_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc69
// CHECK:STDOUT:     %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc69_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:     %Destroy.facet.loc68_19.1: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %.loc68_19.11: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc68_19.1 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %Destroy.facet.loc68_19.2: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %.loc68_19.12: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc68_19.2 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc68_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc68_19.3: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %.loc68_19.13: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc68_19.3 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %Destroy.facet.loc68_19.4: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     %.loc68_19.14: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc68_19.4 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc68_19.2)
// CHECK:STDOUT:     %.loc68_19.15: %Destroy.type = converted constants.%as_type.c79, constants.%impl.elem1.80a [symbolic = %impl.elem1 (constants.%impl.elem1.80a)]
// CHECK:STDOUT:     %.loc68_19.16: %Destroy.type = converted constants.%as_type.c79, constants.%impl.elem1.80a [symbolic = %impl.elem1 (constants.%impl.elem1.80a)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc68(%self.param: ref %Optional.462) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc68_19.1: ref %DefaultOptionalStorage.17f = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc68_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.17f, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.0b7) [concrete = constants.%Destroy.facet.794]
// CHECK:STDOUT:   %.loc68_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.17f, %Destroy.facet.loc68_19.1 [concrete = constants.%Destroy.facet.794]
// CHECK:STDOUT:   %Destroy.facet.loc68_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.17f, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.0b7) [concrete = constants.%Destroy.facet.794]
// CHECK:STDOUT:   %.loc68_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.17f, %Destroy.facet.loc68_19.2 [concrete = constants.%Destroy.facet.794]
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
// CHECK:STDOUT:   %impl.elem2: %.8b3 = impl_witness_access constants.%Iterate.impl_witness.2d2, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.b33]
// CHECK:STDOUT:   %bound_method.loc82_19.1: <bound method> = bound_method %m.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc82_19.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.bf8) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc82_19.2: <bound method> = bound_method %m.ref, %specific_fn.loc82_19.1
// CHECK:STDOUT:   %var: ref %tuple.type.edd = var_storage invalid
// CHECK:STDOUT:   %.loc82_18.1: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.edd to %var = call %bound_method.loc82_19.2(%.loc82_18.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.f7f = impl_witness_access constants.%Iterate.impl_witness.2d2, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.0be]
// CHECK:STDOUT:   %bound_method.loc82_19.3: <bound method> = bound_method %m.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc82_19.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.bf8) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc82_19.4: <bound method> = bound_method %m.ref, %specific_fn.loc82_19.2
// CHECK:STDOUT:   %.loc82_19.1: ref %Optional.462 = temporary_storage
// CHECK:STDOUT:   %.loc82_18.2: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.462 to %.loc82_19.1 = call %bound_method.loc82_19.4(%.loc82_18.2, %var)
// CHECK:STDOUT:   %.loc82_19.2: ref %Optional.462 = temporary %.loc82_19.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc82_19.3: %Optional.HasValue.type.55b = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.HasValue.c25]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.55b = name_ref HasValue, %.loc82_19.3 [concrete = constants.%Optional.HasValue.c25]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc82_19.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.HasValue.specific_fn.f12]
// CHECK:STDOUT:   %bound_method.loc82_19.5: <bound method> = bound_method %.loc82_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc82_19.4: %Optional.462 = acquire_value %.loc82_19.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc82_19.5(%.loc82_19.4)
// CHECK:STDOUT:   %.loc82_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc82_19.6: bool = converted %Optional.HasValue.call, %.loc82_19.5
// CHECK:STDOUT:   if %.loc82_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc82_19.7: %Optional.Get.type.0d8 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.Get.7c7]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.0d8 = name_ref Get, %.loc82_19.7 [concrete = constants.%Optional.Get.7c7]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc82_19.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.7ea) [concrete = constants.%Optional.Get.specific_fn.6fe]
// CHECK:STDOUT:   %bound_method.loc82_19.6: <bound method> = bound_method %.loc82_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc82_19.8: %Optional.462 = acquire_value %.loc82_19.2
// CHECK:STDOUT:   %Optional.Get.call: init %f64.761 = call %bound_method.loc82_19.6(%.loc82_19.8)
// CHECK:STDOUT:   %.loc82_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:   %.loc82_19.10: %f64.761 = converted %Optional.Get.call, %.loc82_19.9
// CHECK:STDOUT:   %f64.loc82: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:   %i: %f64.761 = wrapper_binding i, %.loc82_19.10
// CHECK:STDOUT:   %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:   %impl.elem0.loc83: %.826 = impl_witness_access constants.%AddAssignWith.impl_witness.60a, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.650]
// CHECK:STDOUT:   %bound_method.loc83_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc83
// CHECK:STDOUT:   %specific_fn.loc83: <specific function> = specific_function %impl.elem0.loc83, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.1b4]
// CHECK:STDOUT:   %bound_method.loc83_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc83
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc83_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:   %Destroy.facet.loc82_19.1: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %.loc82_19.11: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc82_19.1 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.2: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %.loc82_19.12: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc82_19.2 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc82_19.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc82_19.3: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %.loc82_19.13: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc82_19.3 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.4: %Destroy.type = facet_value constants.%Optional.462, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e10) [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   %.loc82_19.14: %Destroy.type = converted constants.%Optional.462, %Destroy.facet.loc82_19.4 [concrete = constants.%Destroy.facet.bd8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc82_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc82_19.5: %Destroy.type = facet_value constants.%tuple.type.edd, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.326) [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   %.loc82_19.15: %Destroy.type = converted constants.%tuple.type.edd, %Destroy.facet.loc82_19.5 [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.6: %Destroy.type = facet_value constants.%tuple.type.edd, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.326) [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   %.loc82_19.16: %Destroy.type = converted constants.%tuple.type.edd, %Destroy.facet.loc82_19.6 [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc64_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc64_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc64_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e35
// CHECK:STDOUT:   %r.param_patt.loc64_59.2 => constants.%r.param_patt.e40
// CHECK:STDOUT:   %r.patt.loc64_59.2 => constants.%r.patt.b0b
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.04f) {
// CHECK:STDOUT:   %R.patt.loc64_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc64_17.1 => constants.%facet_value.04f
// CHECK:STDOUT:   %R.as_type.loc64_61.1 => constants.%MutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.992
// CHECK:STDOUT:   %r.param_patt.loc64_59.2 => constants.%r.param_patt.aeb
// CHECK:STDOUT:   %r.patt.loc64_59.2 => constants.%r.patt.892
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc64 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.2d2
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.21f
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.d74
// CHECK:STDOUT:   %.loc68_19.17 => constants.%.8b3
// CHECK:STDOUT:   %impl.elem2.loc68_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.b33
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.aa6
// CHECK:STDOUT:   %as_type => constants.%tuple.type.edd
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.2cb
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.5fa
// CHECK:STDOUT:   %.loc68_19.18 => constants.%.f7f
// CHECK:STDOUT:   %impl.elem3.loc68_19.2 => constants.%T.as_type.as.Iterate.impl.Next.0be
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.e8a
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
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.b0f: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.fb7: %Optional.Get.type.b0f = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.410: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.990: %Optional.HasValue.type.410 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.227: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.272: %T.as_type.as.OptionalStorage.impl.Get.type.227 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.7d5: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ce2: %T.as_type.as.OptionalStorage.impl.Has.type.7d5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.4ae: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.537: %T.as_type.as.OptionalStorage.impl.Some.type.4ae = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b3f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.243: %T.as_type.as.OptionalStorage.impl.None.type.b3f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.8f8: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.134: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.438: %T.as_type.as.Iterate.impl.Next.type.134 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.a75: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.309: %T.as_type.as.Iterate.impl.NewCursor.type.a75 = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.e28: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.989: type = tuple_type (%impl.elem0.8d9, %impl.elem1.e28) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.d81: <witness> = lookup_impl_witness %tuple.type.989, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.79a: <witness> = lookup_impl_witness %tuple.type.989, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.60a: %Destroy.type = facet_value %tuple.type.989, (%SubobjectDestroy.lookup_impl_witness.d81, %DestroyImpl.lookup_impl_witness.79a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.dd9: <witness> = lookup_impl_witness %impl.elem0.7e9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.ec5: <witness> = lookup_impl_witness %impl.elem0.7e9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.513: <witness> = lookup_impl_witness %impl.elem0.7e9, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.994: %facet_type.130 = facet_value %impl.elem0.7e9, (%SubobjectDestroy.lookup_impl_witness.dd9, %DestroyImpl.lookup_impl_witness.ec5, %Copy.lookup_impl_witness.513) [symbolic]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.71a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f05) [concrete]
// CHECK:STDOUT:   %const.dd6: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.69c: type = ptr_type %const.dd6 [concrete]
// CHECK:STDOUT:   %ptr.233: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.e8b65f.2: type = fn_type @ValueType.Op.2 [concrete]
// CHECK:STDOUT:   %ValueType.Op.70766f.2: %ValueType.Op.type.e8b65f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b11: <witness> = custom_witness (%ValueType.Op.70766f.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.b47: %facet_type.130 = facet_value %ValueType, (%custom_witness.42c, %DestroyImpl.impl_witness.71a, %custom_witness.b11) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.9de: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.b47> [concrete]
// CHECK:STDOUT:   %pattern_type.b3b: type = pattern_type %Iterate_where.type.9de [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.b3b = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.9de = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.a8a: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.f53: %pattern_type.a8a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.cfd: %pattern_type.a8a = wrapper_binding_pattern r, %r.param_patt.f53 [symbolic]
// CHECK:STDOUT:   %i.patt.7b3: %pattern_type.c43 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.ab0: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.9b6: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.ab0) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.c4b: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.9b6) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.611: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.9b6) [symbolic]
// CHECK:STDOUT:   %.f9e: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.c4b, %Iterate.facet.9b6 [symbolic]
// CHECK:STDOUT:   %impl.elem2.7d3: %.f9e = impl_witness_access %Iterate.lookup_impl_witness.ab0, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.845: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.ab0, element1 [symbolic]
// CHECK:STDOUT:   %as_type.a67: type = facet_access_type %impl.elem1.845 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.628: <specific function> = specific_impl_function %impl.elem2.7d3, @Iterate.WithSelf.NewCursor(%Iterate.facet.9b6) [symbolic]
// CHECK:STDOUT:   %.88c: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.611, %Iterate.facet.9b6 [symbolic]
// CHECK:STDOUT:   %impl.elem3.8e3: %.88c = impl_witness_access %Iterate.lookup_impl_witness.ab0, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.3ba: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.b47) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a52: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.b47) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c07: %Destroy.type = facet_value %ValueType, (%custom_witness.42c, %DestroyImpl.impl_witness.71a) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.b6a: %Destroy.type = facet_value %DefaultOptionalStorage.3ba, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.a52) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.42b: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.b47) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.af7: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.42b) [concrete]
// CHECK:STDOUT:   %Optional.ac6: type = class_type @Optional, @Optional(%OptionalStorage.facet.af7) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.1d2: <specific function> = specific_impl_function %impl.elem3.8e3, @Iterate.WithSelf.Next(%Iterate.facet.9b6) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.0c0: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.af7) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.06f: %Optional.HasValue.type.0c0 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.01c: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.af7) [concrete]
// CHECK:STDOUT:   %Optional.Get.c29: %Optional.Get.type.01c = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.193: <specific function> = specific_function %Optional.HasValue.06f, @Optional.HasValue(%OptionalStorage.facet.af7) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.3a7: <specific function> = specific_function %Optional.Get.c29, @Optional.Get(%OptionalStorage.facet.af7) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc31 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.039: %SubobjectDestroy.type = facet_value %Optional.ac6, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.401: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.039) [concrete]
// CHECK:STDOUT:   %Destroy.facet.50e: %Destroy.type = facet_value %Optional.ac6, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.401) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.870: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.636) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.1: %Iterator.Op.type.1ddfc7.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d25: <witness> = custom_witness (%ValueType, %Iterator.Op.99145f.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.2: %Iterator.Op.type.1ddfc7.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.1e6: <witness> = custom_witness (%Iterator.Op.99145f.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.341: %SubobjectDestroy.type = facet_value %Iterator, (%custom_witness.1e6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c16: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.341) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.3: %Iterator.Op.type.1ddfc7.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.cee: <witness> = custom_witness (%Iterator.Op.99145f.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0d1: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Sentinel) [concrete]
// CHECK:STDOUT:   %facet_value.17a: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.280, %DestroyImpl.impl_witness.870, %custom_witness.42c, %DestroyImpl.impl_witness.71a, %custom_witness.b11, %custom_witness.1e6, %DestroyImpl.impl_witness.c16, %custom_witness.d25, %custom_witness.cee, %custom_witness.0d1, %custom_witness.db4) [concrete]
// CHECK:STDOUT:   %tuple.type.f39: type = tuple_type (%Iterator, %Sentinel) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b52: %SubobjectDestroy.type = facet_value %tuple.type.f39, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.395: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b52) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6d7: %Destroy.type = facet_value %tuple.type.f39, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.395) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.b46: <witness> = impl_witness imports.%Iterate.impl_witness_table.080, @T.as_type.as.Iterate.impl(%facet_value.17a) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.d12: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.17a) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.545: %T.as_type.as.Iterate.impl.NewCursor.type.d12 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.1c8: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.17a) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.593: %T.as_type.as.Iterate.impl.Next.type.1c8 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.f10: %Iterate_where.type.9de = facet_value %ConstRange, (%Iterate.impl_witness.b46) [concrete]
// CHECK:STDOUT:   %r.param_patt.ac5: %pattern_type.c1d = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.97f: %pattern_type.c1d = wrapper_binding_pattern r, %r.param_patt.ac5 [concrete]
// CHECK:STDOUT:   %Iterate.facet.5a4: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.b46) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.e81: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.5a4) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.c2d: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.5a4) [concrete]
// CHECK:STDOUT:   %.0e5: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.e81, %Iterate.facet.5a4 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.545, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.17a) [concrete]
// CHECK:STDOUT:   %.1c1: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.c2d, %Iterate.facet.5a4 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.593, @T.as_type.as.Iterate.impl.Next(%facet_value.17a) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.ea7: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.6d7) [concrete]
// CHECK:STDOUT:   %complete_type.1a7: <witness> = complete_type_witness %tuple.type.f39 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .DiffADL = %DiffADL
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.35e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b3f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.243)]
// CHECK:STDOUT:   %Core.import_ref.c55: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.4ae) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.537)]
// CHECK:STDOUT:   %Core.import_ref.983: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.7d5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ce2)]
// CHECK:STDOUT:   %Core.import_ref.77c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.227) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.272)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.35e, %Core.import_ref.c55, %Core.import_ref.983, %Core.import_ref.77c, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.ff7: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.ff7), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.20e: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.a75) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.309)]
// CHECK:STDOUT:   %Core.import_ref.c76: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.134) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.438)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.080 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.20e, %Core.import_ref.c76), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %DiffADL: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .ValueType = %ValueType.decl
// CHECK:STDOUT:     .ConstRange = %ConstRange.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ValueType.decl: type = class_decl @ValueType [concrete = constants.%ValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.29e: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.29e), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ConstRange.decl: type = class_decl @ConstRange [concrete = constants.%ConstRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc27_17.2: %Iterate_where.type.9de) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc27_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.ab0)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc27_79.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.9b6)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.c4b)]
// CHECK:STDOUT:   %.loc31_37.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc31_37.20 (constants.%.f9e)]
// CHECK:STDOUT:   %impl.elem2.loc31_37.2: @TestIterate.%.loc31_37.20 (%.f9e) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc31_37.2 (constants.%impl.elem2.7d3)]
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.3: <specific function> = specific_impl_function %impl.elem2.loc31_37.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc31_37.3 (constants.%specific_impl_fn.628)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.611)]
// CHECK:STDOUT:   %.loc31_37.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc31_37.21 (constants.%.88c)]
// CHECK:STDOUT:   %impl.elem3.loc31_37.2: @TestIterate.%.loc31_37.21 (%.88c) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc31_37.2 (constants.%impl.elem3.8e3)]
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.4: <specific function> = specific_impl_function %impl.elem3.loc31_37.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc31_37.4 (constants.%specific_impl_fn.1d2)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc27_79.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.c43 = value_binding_pattern i [concrete = constants.%i.patt.7b3]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc27_79.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc31_37.1: @TestIterate.%.loc31_37.20 (%.f9e) = impl_witness_access constants.%Iterate.lookup_impl_witness.ab0, element2 [symbolic = %impl.elem2.loc31_37.2 (constants.%impl.elem2.7d3)]
// CHECK:STDOUT:     %bound_method.loc31_37.1: <bound method> = bound_method %r.ref, %impl.elem2.loc31_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc31_37.1: <specific function> = specific_impl_function %impl.elem2.loc31_37.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.9b6) [symbolic = %specific_impl_fn.loc31_37.3 (constants.%specific_impl_fn.628)]
// CHECK:STDOUT:     %bound_method.loc31_37.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc31_37.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.a67) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.a67) to %var = call %bound_method.loc31_37.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc31_37.1: @TestIterate.%.loc31_37.21 (%.88c) = impl_witness_access constants.%Iterate.lookup_impl_witness.ab0, element3 [symbolic = %impl.elem3.loc31_37.2 (constants.%impl.elem3.8e3)]
// CHECK:STDOUT:     %bound_method.loc31_37.3: <bound method> = bound_method %r.ref, %impl.elem3.loc31_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc31_37.2: <specific function> = specific_impl_function %impl.elem3.loc31_37.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.9b6) [symbolic = %specific_impl_fn.loc31_37.4 (constants.%specific_impl_fn.1d2)]
// CHECK:STDOUT:     %bound_method.loc31_37.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc31_37.2
// CHECK:STDOUT:     %.loc31_37.1: ref %Optional.ac6 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.ac6 to %.loc31_37.1 = call %bound_method.loc31_37.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc31_37.2: ref %Optional.ac6 = temporary %.loc31_37.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc31_37.3: %Optional.HasValue.type.0c0 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.af7) [concrete = constants.%Optional.HasValue.06f]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.0c0 = name_ref HasValue, %.loc31_37.3 [concrete = constants.%Optional.HasValue.06f]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc31_37.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.af7) [concrete = constants.%Optional.HasValue.specific_fn.193]
// CHECK:STDOUT:     %bound_method.loc31_37.5: <bound method> = bound_method %.loc31_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc31_37.4: %Optional.ac6 = acquire_value %.loc31_37.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc31_37.5(%.loc31_37.4)
// CHECK:STDOUT:     %.loc31_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc31_37.6: bool = converted %Optional.HasValue.call, %.loc31_37.5
// CHECK:STDOUT:     if %.loc31_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc31_37.7: %Optional.Get.type.01c = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.af7) [concrete = constants.%Optional.Get.c29]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.01c = name_ref Get, %.loc31_37.7 [concrete = constants.%Optional.Get.c29]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc31_37.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.af7) [concrete = constants.%Optional.Get.specific_fn.3a7]
// CHECK:STDOUT:     %bound_method.loc31_37.6: <bound method> = bound_method %.loc31_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc31_37.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc31_37.9: %Optional.ac6 = acquire_value %.loc31_37.2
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
// CHECK:STDOUT:     %Destroy.facet.loc31_37.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.71a) [concrete = constants.%Destroy.facet.c07]
// CHECK:STDOUT:     %.loc31_37.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc31_37.1 [concrete = constants.%Destroy.facet.c07]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.71a) [concrete = constants.%Destroy.facet.c07]
// CHECK:STDOUT:     %.loc31_37.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc31_37.2 [concrete = constants.%Destroy.facet.c07]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc31_37.10)
// CHECK:STDOUT:     %Destroy.facet.loc31_37.3: %Destroy.type = facet_value constants.%Optional.ac6, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.401) [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:     %.loc31_37.14: %Destroy.type = converted constants.%Optional.ac6, %Destroy.facet.loc31_37.3 [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.4: %Destroy.type = facet_value constants.%Optional.ac6, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.401) [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:     %.loc31_37.15: %Destroy.type = converted constants.%Optional.ac6, %Destroy.facet.loc31_37.4 [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc31_37.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc31_37.5: %Destroy.type = facet_value constants.%Optional.ac6, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.401) [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:     %.loc31_37.16: %Destroy.type = converted constants.%Optional.ac6, %Destroy.facet.loc31_37.5 [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.6: %Destroy.type = facet_value constants.%Optional.ac6, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.401) [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:     %.loc31_37.17: %Destroy.type = converted constants.%Optional.ac6, %Destroy.facet.loc31_37.6 [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc31_37.2)
// CHECK:STDOUT:     %.loc31_37.18: %Destroy.type = converted constants.%as_type.a67, constants.%impl.elem1.845 [symbolic = %impl.elem1 (constants.%impl.elem1.845)]
// CHECK:STDOUT:     %.loc31_37.19: %Destroy.type = converted constants.%as_type.a67, constants.%impl.elem1.845 [symbolic = %impl.elem1 (constants.%impl.elem1.845)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31(%self.param: ref %Optional.ac6) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc31_37.1: ref %DefaultOptionalStorage.3ba = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc31_37.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.3ba, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.a52) [concrete = constants.%Destroy.facet.b6a]
// CHECK:STDOUT:   %.loc31_37.2: %Destroy.type = converted constants.%DefaultOptionalStorage.3ba, %Destroy.facet.loc31_37.1 [concrete = constants.%Destroy.facet.b6a]
// CHECK:STDOUT:   %Destroy.facet.loc31_37.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.3ba, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.a52) [concrete = constants.%Destroy.facet.b6a]
// CHECK:STDOUT:   %.loc31_37.3: %Destroy.type = converted constants.%DefaultOptionalStorage.3ba, %Destroy.facet.loc31_37.2 [concrete = constants.%Destroy.facet.b6a]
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
// CHECK:STDOUT:   %impl.elem2: %.0e5 = impl_witness_access constants.%Iterate.impl_witness.b46, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.545]
// CHECK:STDOUT:   %bound_method.loc45_37.1: <bound method> = bound_method %c.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc45_37.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.17a) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_37.2: <bound method> = bound_method %c.ref, %specific_fn.loc45_37.1
// CHECK:STDOUT:   %var: ref %tuple.type.f39 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.f39 to %var = call %bound_method.loc45_37.2(%c.ref)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.1c1 = impl_witness_access constants.%Iterate.impl_witness.b46, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.593]
// CHECK:STDOUT:   %bound_method.loc45_37.3: <bound method> = bound_method %c.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc45_37.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.17a) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_37.4: <bound method> = bound_method %c.ref, %specific_fn.loc45_37.2
// CHECK:STDOUT:   %.loc45_37.1: ref %Optional.ac6 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.ac6 to %.loc45_37.1 = call %bound_method.loc45_37.4(%c.ref, %var)
// CHECK:STDOUT:   %.loc45_37.2: ref %Optional.ac6 = temporary %.loc45_37.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc45_37.3: %Optional.HasValue.type.0c0 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.af7) [concrete = constants.%Optional.HasValue.06f]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.0c0 = name_ref HasValue, %.loc45_37.3 [concrete = constants.%Optional.HasValue.06f]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc45_37.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.af7) [concrete = constants.%Optional.HasValue.specific_fn.193]
// CHECK:STDOUT:   %bound_method.loc45_37.5: <bound method> = bound_method %.loc45_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc45_37.4: %Optional.ac6 = acquire_value %.loc45_37.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc45_37.5(%.loc45_37.4)
// CHECK:STDOUT:   %.loc45_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc45_37.6: bool = converted %Optional.HasValue.call, %.loc45_37.5
// CHECK:STDOUT:   if %.loc45_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc45_37.7: %Optional.Get.type.01c = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.af7) [concrete = constants.%Optional.Get.c29]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.01c = name_ref Get, %.loc45_37.7 [concrete = constants.%Optional.Get.c29]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc45_37.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.af7) [concrete = constants.%Optional.Get.specific_fn.3a7]
// CHECK:STDOUT:   %bound_method.loc45_37.6: <bound method> = bound_method %.loc45_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc45_37.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:   %.loc45_37.9: %Optional.ac6 = acquire_value %.loc45_37.2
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
// CHECK:STDOUT:   %Destroy.facet.loc45_37.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.71a) [concrete = constants.%Destroy.facet.c07]
// CHECK:STDOUT:   %.loc45_37.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc45_37.1 [concrete = constants.%Destroy.facet.c07]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.71a) [concrete = constants.%Destroy.facet.c07]
// CHECK:STDOUT:   %.loc45_37.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc45_37.2 [concrete = constants.%Destroy.facet.c07]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc45_37.10)
// CHECK:STDOUT:   %Destroy.facet.loc45_37.3: %Destroy.type = facet_value constants.%Optional.ac6, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.401) [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:   %.loc45_37.14: %Destroy.type = converted constants.%Optional.ac6, %Destroy.facet.loc45_37.3 [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.4: %Destroy.type = facet_value constants.%Optional.ac6, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.401) [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:   %.loc45_37.15: %Destroy.type = converted constants.%Optional.ac6, %Destroy.facet.loc45_37.4 [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc45_37.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc45_37.5: %Destroy.type = facet_value constants.%Optional.ac6, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.401) [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:   %.loc45_37.16: %Destroy.type = converted constants.%Optional.ac6, %Destroy.facet.loc45_37.5 [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.6: %Destroy.type = facet_value constants.%Optional.ac6, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.401) [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:   %.loc45_37.17: %Destroy.type = converted constants.%Optional.ac6, %Destroy.facet.loc45_37.6 [concrete = constants.%Destroy.facet.50e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc45_37.2)
// CHECK:STDOUT:   %Destroy.facet.loc45_37.7: %Destroy.type = facet_value constants.%tuple.type.f39, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.395) [concrete = constants.%Destroy.facet.6d7]
// CHECK:STDOUT:   %.loc45_37.18: %Destroy.type = converted constants.%tuple.type.f39, %Destroy.facet.loc45_37.7 [concrete = constants.%Destroy.facet.6d7]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.8: %Destroy.type = facet_value constants.%tuple.type.f39, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.395) [concrete = constants.%Destroy.facet.6d7]
// CHECK:STDOUT:   %.loc45_37.19: %Destroy.type = converted constants.%tuple.type.f39, %Destroy.facet.loc45_37.8 [concrete = constants.%Destroy.facet.6d7]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc27_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc27_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc27_79.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a8a
// CHECK:STDOUT:   %r.param_patt.loc27_77.2 => constants.%r.param_patt.f53
// CHECK:STDOUT:   %r.patt.loc27_77.2 => constants.%r.patt.cfd
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.f10) {
// CHECK:STDOUT:   %R.patt.loc27_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc27_17.1 => constants.%facet_value.f10
// CHECK:STDOUT:   %R.as_type.loc27_79.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c1d
// CHECK:STDOUT:   %r.param_patt.loc27_77.2 => constants.%r.param_patt.ac5
// CHECK:STDOUT:   %r.patt.loc27_77.2 => constants.%r.patt.97f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc27 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.b46
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.5a4
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.e81
// CHECK:STDOUT:   %.loc31_37.20 => constants.%.0e5
// CHECK:STDOUT:   %impl.elem2.loc31_37.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.545
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.6d7
// CHECK:STDOUT:   %as_type => constants.%tuple.type.f39
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.1a7
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.c2d
// CHECK:STDOUT:   %.loc31_37.21 => constants.%.1c1
// CHECK:STDOUT:   %impl.elem3.loc31_37.2 => constants.%T.as_type.as.Iterate.impl.Next.593
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.ea7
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
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.b0f: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.fb7: %Optional.Get.type.b0f = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.410: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.990: %Optional.HasValue.type.410 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.227: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.272: %T.as_type.as.OptionalStorage.impl.Get.type.227 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.7d5: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ce2: %T.as_type.as.OptionalStorage.impl.Has.type.7d5 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %ValueType: type = class_type @ValueType [concrete]
// CHECK:STDOUT:   %pattern_type.d2d: type = pattern_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.ebbfcc.1: type = fn_type @ValueType.Op.1 [concrete]
// CHECK:STDOUT:   %ValueType.Op.1d673b.1: %ValueType.Op.type.ebbfcc.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5eef: <witness> = custom_witness (%ValueType.Op.1d673b.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f02: %SubobjectDestroy.type = facet_value %ValueType, (%custom_witness.5eef) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.337: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f02) [concrete]
// CHECK:STDOUT:   %const.91f: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.5f4: type = ptr_type %const.91f [concrete]
// CHECK:STDOUT:   %ptr.9c6: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.ebbfcc.2: type = fn_type @ValueType.Op.2 [concrete]
// CHECK:STDOUT:   %ValueType.Op.1d673b.2: %ValueType.Op.type.ebbfcc.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.57b: <witness> = custom_witness (%ValueType.Op.1d673b.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.da0: %facet_type.130 = facet_value %ValueType, (%custom_witness.5eef, %DestroyImpl.impl_witness.337, %custom_witness.57b) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.dd0: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.da0> [concrete]
// CHECK:STDOUT:   %pattern_type.65e: type = pattern_type %Iterate_where.type.dd0 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.65e = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.dd0 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.cd4: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.cd4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt: %pattern_type.cd4 = wrapper_binding_pattern r, %r.param_patt [symbolic]
// CHECK:STDOUT:   %i.patt.479: %pattern_type.d2d = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.ae5: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.2a7: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.ae5) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.d03: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.2a7) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.ca3: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.2a7) [symbolic]
// CHECK:STDOUT:   %.e7d: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.d03, %Iterate.facet.2a7 [symbolic]
// CHECK:STDOUT:   %impl.elem2.8af: %.e7d = impl_witness_access %Iterate.lookup_impl_witness.ae5, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.62d: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.ae5, element1 [symbolic]
// CHECK:STDOUT:   %as_type.fe2: type = facet_access_type %impl.elem1.62d [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.ac5: <specific function> = specific_impl_function %impl.elem2.8af, @Iterate.WithSelf.NewCursor(%Iterate.facet.2a7) [symbolic]
// CHECK:STDOUT:   %.446: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.ca3, %Iterate.facet.2a7 [symbolic]
// CHECK:STDOUT:   %impl.elem3.e27: %.446 = impl_witness_access %Iterate.lookup_impl_witness.ae5, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.d00: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.da0) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.11f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.da0) [concrete]
// CHECK:STDOUT:   %Destroy.facet.42a: %Destroy.type = facet_value %ValueType, (%custom_witness.5eef, %DestroyImpl.impl_witness.337) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.8f3: %Destroy.type = facet_value %DefaultOptionalStorage.d00, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.11f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.409: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.da0) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.32f: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.409) [concrete]
// CHECK:STDOUT:   %Optional.7d0: type = class_type @Optional, @Optional(%OptionalStorage.facet.32f) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.caa: <specific function> = specific_impl_function %impl.elem3.e27, @Iterate.WithSelf.Next(%Iterate.facet.2a7) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.9da: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.32f) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.87f: %Optional.HasValue.type.9da = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.00f: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.32f) [concrete]
// CHECK:STDOUT:   %Optional.Get.3ad: %Optional.Get.type.00f = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.d37: <specific function> = specific_function %Optional.HasValue.87f, @Optional.HasValue(%OptionalStorage.facet.32f) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.3ad, @Optional.Get(%OptionalStorage.facet.32f) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc73 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.41a: %SubobjectDestroy.type = facet_value %Optional.7d0, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5ae: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.41a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4d6: %Destroy.type = facet_value %Optional.7d0, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.5ae) [concrete]
// CHECK:STDOUT:   %MutableRange: type = class_type @MutableRange [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .DiffMutableADL = %DiffMutableADL
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.8c9 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f3c = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.983: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.7d5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ce2)]
// CHECK:STDOUT:   %Core.import_ref.77c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.227) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.272)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.8c9, %Core.import_ref.f3c, %Core.import_ref.983, %Core.import_ref.77c, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.ff7: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.ff7), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %DiffMutableADL: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .ValueType = %ValueType.decl
// CHECK:STDOUT:     .MutableRange = %MutableRange.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ValueType.decl: type = class_decl @ValueType [concrete = constants.%ValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.29e: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.29e), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MutableRange.decl: type = class_decl @MutableRange [concrete = constants.%MutableRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc69_17.2: %Iterate_where.type.dd0) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc69_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.ae5)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc69_86.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.2a7)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.d03)]
// CHECK:STDOUT:   %.loc73_44.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc73_44.20 (constants.%.e7d)]
// CHECK:STDOUT:   %impl.elem2.loc73_44.2: @TestIterate.%.loc73_44.20 (%.e7d) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc73_44.2 (constants.%impl.elem2.8af)]
// CHECK:STDOUT:   %specific_impl_fn.loc73_44.3: <specific function> = specific_impl_function %impl.elem2.loc73_44.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc73_44.3 (constants.%specific_impl_fn.ac5)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.ca3)]
// CHECK:STDOUT:   %.loc73_44.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc73_44.21 (constants.%.446)]
// CHECK:STDOUT:   %impl.elem3.loc73_44.2: @TestIterate.%.loc73_44.21 (%.446) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc73_44.2 (constants.%impl.elem3.e27)]
// CHECK:STDOUT:   %specific_impl_fn.loc73_44.4: <specific function> = specific_impl_function %impl.elem3.loc73_44.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc73_44.4 (constants.%specific_impl_fn.caa)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc69_86.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.d2d = value_binding_pattern i [concrete = constants.%i.patt.479]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc69_86.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc73_44.1: @TestIterate.%.loc73_44.20 (%.e7d) = impl_witness_access constants.%Iterate.lookup_impl_witness.ae5, element2 [symbolic = %impl.elem2.loc73_44.2 (constants.%impl.elem2.8af)]
// CHECK:STDOUT:     %bound_method.loc73_44.1: <bound method> = bound_method %r.ref, %impl.elem2.loc73_44.1
// CHECK:STDOUT:     %specific_impl_fn.loc73_44.1: <specific function> = specific_impl_function %impl.elem2.loc73_44.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.2a7) [symbolic = %specific_impl_fn.loc73_44.3 (constants.%specific_impl_fn.ac5)]
// CHECK:STDOUT:     %bound_method.loc73_44.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc73_44.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.fe2) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.fe2) to %var = call %bound_method.loc73_44.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc73_44.1: @TestIterate.%.loc73_44.21 (%.446) = impl_witness_access constants.%Iterate.lookup_impl_witness.ae5, element3 [symbolic = %impl.elem3.loc73_44.2 (constants.%impl.elem3.e27)]
// CHECK:STDOUT:     %bound_method.loc73_44.3: <bound method> = bound_method %r.ref, %impl.elem3.loc73_44.1
// CHECK:STDOUT:     %specific_impl_fn.loc73_44.2: <specific function> = specific_impl_function %impl.elem3.loc73_44.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.2a7) [symbolic = %specific_impl_fn.loc73_44.4 (constants.%specific_impl_fn.caa)]
// CHECK:STDOUT:     %bound_method.loc73_44.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc73_44.2
// CHECK:STDOUT:     %.loc73_44.1: ref %Optional.7d0 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.7d0 to %.loc73_44.1 = call %bound_method.loc73_44.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc73_44.2: ref %Optional.7d0 = temporary %.loc73_44.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc73_44.3: %Optional.HasValue.type.9da = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.32f) [concrete = constants.%Optional.HasValue.87f]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.9da = name_ref HasValue, %.loc73_44.3 [concrete = constants.%Optional.HasValue.87f]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc73_44.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.32f) [concrete = constants.%Optional.HasValue.specific_fn.d37]
// CHECK:STDOUT:     %bound_method.loc73_44.5: <bound method> = bound_method %.loc73_44.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc73_44.4: %Optional.7d0 = acquire_value %.loc73_44.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc73_44.5(%.loc73_44.4)
// CHECK:STDOUT:     %.loc73_44.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc73_44.6: bool = converted %Optional.HasValue.call, %.loc73_44.5
// CHECK:STDOUT:     if %.loc73_44.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc73_44.7: %Optional.Get.type.00f = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.32f) [concrete = constants.%Optional.Get.3ad]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.00f = name_ref Get, %.loc73_44.7 [concrete = constants.%Optional.Get.3ad]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc73_44.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.32f) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:     %bound_method.loc73_44.6: <bound method> = bound_method %.loc73_44.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc73_44.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc73_44.9: %Optional.7d0 = acquire_value %.loc73_44.2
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
// CHECK:STDOUT:     %Destroy.facet.loc73_44.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.5eef, constants.%DestroyImpl.impl_witness.337) [concrete = constants.%Destroy.facet.42a]
// CHECK:STDOUT:     %.loc73_44.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc73_44.1 [concrete = constants.%Destroy.facet.42a]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.5eef, constants.%DestroyImpl.impl_witness.337) [concrete = constants.%Destroy.facet.42a]
// CHECK:STDOUT:     %.loc73_44.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc73_44.2 [concrete = constants.%Destroy.facet.42a]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc73_44.10)
// CHECK:STDOUT:     %Destroy.facet.loc73_44.3: %Destroy.type = facet_value constants.%Optional.7d0, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.5ae) [concrete = constants.%Destroy.facet.4d6]
// CHECK:STDOUT:     %.loc73_44.14: %Destroy.type = converted constants.%Optional.7d0, %Destroy.facet.loc73_44.3 [concrete = constants.%Destroy.facet.4d6]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.4: %Destroy.type = facet_value constants.%Optional.7d0, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.5ae) [concrete = constants.%Destroy.facet.4d6]
// CHECK:STDOUT:     %.loc73_44.15: %Destroy.type = converted constants.%Optional.7d0, %Destroy.facet.loc73_44.4 [concrete = constants.%Destroy.facet.4d6]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc73_44.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc73_44.5: %Destroy.type = facet_value constants.%Optional.7d0, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.5ae) [concrete = constants.%Destroy.facet.4d6]
// CHECK:STDOUT:     %.loc73_44.16: %Destroy.type = converted constants.%Optional.7d0, %Destroy.facet.loc73_44.5 [concrete = constants.%Destroy.facet.4d6]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.6: %Destroy.type = facet_value constants.%Optional.7d0, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.5ae) [concrete = constants.%Destroy.facet.4d6]
// CHECK:STDOUT:     %.loc73_44.17: %Destroy.type = converted constants.%Optional.7d0, %Destroy.facet.loc73_44.6 [concrete = constants.%Destroy.facet.4d6]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc73_44.2)
// CHECK:STDOUT:     %.loc73_44.18: %Destroy.type = converted constants.%as_type.fe2, constants.%impl.elem1.62d [symbolic = %impl.elem1 (constants.%impl.elem1.62d)]
// CHECK:STDOUT:     %.loc73_44.19: %Destroy.type = converted constants.%as_type.fe2, constants.%impl.elem1.62d [symbolic = %impl.elem1 (constants.%impl.elem1.62d)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc73(%self.param: ref %Optional.7d0) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc73_44.1: ref %DefaultOptionalStorage.d00 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc73_44.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.d00, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.11f) [concrete = constants.%Destroy.facet.8f3]
// CHECK:STDOUT:   %.loc73_44.2: %Destroy.type = converted constants.%DefaultOptionalStorage.d00, %Destroy.facet.loc73_44.1 [concrete = constants.%Destroy.facet.8f3]
// CHECK:STDOUT:   %Destroy.facet.loc73_44.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.d00, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.11f) [concrete = constants.%Destroy.facet.8f3]
// CHECK:STDOUT:   %.loc73_44.3: %Destroy.type = converted constants.%DefaultOptionalStorage.d00, %Destroy.facet.loc73_44.2 [concrete = constants.%Destroy.facet.8f3]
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
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.cd4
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
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.b0f: type = fn_type @Optional.Get, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Get.fb7: %Optional.Get.type.b0f = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.410: type = fn_type @Optional.HasValue, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.990: %Optional.HasValue.type.410 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.227: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.272: %T.as_type.as.OptionalStorage.impl.Get.type.227 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.7d5: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ce2: %T.as_type.as.OptionalStorage.impl.Has.type.7d5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.4ae: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.537: %T.as_type.as.OptionalStorage.impl.Some.type.4ae = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b3f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.243: %T.as_type.as.OptionalStorage.impl.None.type.b3f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.8f8: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.134: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.438: %T.as_type.as.Iterate.impl.Next.type.134 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.a75: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.309: %T.as_type.as.Iterate.impl.NewCursor.type.a75 = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.e28: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.989: type = tuple_type (%impl.elem0.8d9, %impl.elem1.e28) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.d81: <witness> = lookup_impl_witness %tuple.type.989, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.79a: <witness> = lookup_impl_witness %tuple.type.989, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.60a: %Destroy.type = facet_value %tuple.type.989, (%SubobjectDestroy.lookup_impl_witness.d81, %DestroyImpl.lookup_impl_witness.79a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.dd9: <witness> = lookup_impl_witness %impl.elem0.7e9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.ec5: <witness> = lookup_impl_witness %impl.elem0.7e9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.513: <witness> = lookup_impl_witness %impl.elem0.7e9, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.994: %facet_type.130 = facet_value %impl.elem0.7e9, (%SubobjectDestroy.lookup_impl_witness.dd9, %DestroyImpl.lookup_impl_witness.ec5, %Copy.lookup_impl_witness.513) [symbolic]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e63) [concrete]
// CHECK:STDOUT:   %const.924: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.403: type = ptr_type %const.924 [concrete]
// CHECK:STDOUT:   %ptr.6ed: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.307780.2: type = fn_type @ValueType.Op.2 [concrete]
// CHECK:STDOUT:   %ValueType.Op.a975b3.2: %ValueType.Op.type.307780.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.4f3: <witness> = custom_witness (%ValueType.Op.a975b3.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.1b3: %facet_type.130 = facet_value %ValueType, (%custom_witness.d52, %DestroyImpl.impl_witness.1e9, %custom_witness.4f3) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.b9b: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.1b3> [concrete]
// CHECK:STDOUT:   %pattern_type.be7: type = pattern_type %Iterate_where.type.b9b [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.be7 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.b9b = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.2fc: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.3af: %pattern_type.2fc = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.3b7: %pattern_type.2fc = wrapper_binding_pattern r, %r.param_patt.3af [symbolic]
// CHECK:STDOUT:   %i.patt.c34: %pattern_type.e09 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.8c4: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.c08: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.8c4) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.fa7: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.c08) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.df9: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.c08) [symbolic]
// CHECK:STDOUT:   %.85b: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.fa7, %Iterate.facet.c08 [symbolic]
// CHECK:STDOUT:   %impl.elem2.bc9: %.85b = impl_witness_access %Iterate.lookup_impl_witness.8c4, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.b49: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.8c4, element1 [symbolic]
// CHECK:STDOUT:   %as_type.8f9: type = facet_access_type %impl.elem1.b49 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.859: <specific function> = specific_impl_function %impl.elem2.bc9, @Iterate.WithSelf.NewCursor(%Iterate.facet.c08) [symbolic]
// CHECK:STDOUT:   %.d42: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.df9, %Iterate.facet.c08 [symbolic]
// CHECK:STDOUT:   %impl.elem3.908: %.d42 = impl_witness_access %Iterate.lookup_impl_witness.8c4, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.423: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.1b3) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.84d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.f19, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.1b3) [concrete]
// CHECK:STDOUT:   %Destroy.facet.8f6: %Destroy.type = facet_value %ValueType, (%custom_witness.d52, %DestroyImpl.impl_witness.1e9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.609: %Destroy.type = facet_value %DefaultOptionalStorage.423, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.84d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.5dc: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.1b3) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.ae6: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.5dc) [concrete]
// CHECK:STDOUT:   %Optional.f3b: type = class_type @Optional, @Optional(%OptionalStorage.facet.ae6) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.453: <specific function> = specific_impl_function %impl.elem3.908, @Iterate.WithSelf.Next(%Iterate.facet.c08) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.ca8: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.ae6) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.7ba: %Optional.HasValue.type.ca8 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.2e5: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.ae6) [concrete]
// CHECK:STDOUT:   %Optional.Get.c42: %Optional.Get.type.2e5 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.60c: <specific function> = specific_function %Optional.HasValue.7ba, @Optional.HasValue(%OptionalStorage.facet.ae6) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.c74: <specific function> = specific_function %Optional.Get.c42, @Optional.Get(%OptionalStorage.facet.ae6) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc81 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3ed: %SubobjectDestroy.type = facet_value %Optional.f3b, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.aa3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.3ed) [concrete]
// CHECK:STDOUT:   %Destroy.facet.0dd: %Destroy.type = facet_value %Optional.f3b, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.aa3) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.aaa: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8b6) [concrete]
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
// CHECK:STDOUT:   %facet_value.9c8: %CppRange_where.type.4d3 = facet_value %MutableAndConstRange, (%custom_witness.240, %DestroyImpl.impl_witness.aaa, %custom_witness.d52, %DestroyImpl.impl_witness.1e9, %custom_witness.4f3, %custom_witness.240, %DestroyImpl.impl_witness.aaa, %custom_witness.0ca, %custom_witness.1f5, %custom_witness.ead, %custom_witness.8cf) [concrete]
// CHECK:STDOUT:   %tuple.type.dab: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.453: %SubobjectDestroy.type = facet_value %tuple.type.dab, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b2d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.453) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7ac: %Destroy.type = facet_value %tuple.type.dab, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.b2d) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.39b: <witness> = impl_witness imports.%Iterate.impl_witness_table.080, @T.as_type.as.Iterate.impl(%facet_value.9c8) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.1b8: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.9c8) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.de0: %T.as_type.as.Iterate.impl.NewCursor.type.1b8 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.e1a: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.9c8) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.88a: %T.as_type.as.Iterate.impl.Next.type.e1a = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.7fe: %Iterate_where.type.b9b = facet_value %MutableAndConstRange, (%Iterate.impl_witness.39b) [concrete]
// CHECK:STDOUT:   %r.param_patt.3a6: %pattern_type.fdb = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.403: %pattern_type.fdb = wrapper_binding_pattern r, %r.param_patt.3a6 [concrete]
// CHECK:STDOUT:   %Iterate.facet.b6f: %Iterate.type = facet_value %MutableAndConstRange, (%Iterate.impl_witness.39b) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.4aa: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.b6f) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.00b: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.b6f) [concrete]
// CHECK:STDOUT:   %.f28: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.4aa, %Iterate.facet.b6f [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.de0, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.9c8) [concrete]
// CHECK:STDOUT:   %.e93: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.00b, %Iterate.facet.b6f [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.88a, @T.as_type.as.Iterate.impl.Next(%facet_value.9c8) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.120: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.7ac) [concrete]
// CHECK:STDOUT:   %complete_type.2cb: <witness> = complete_type_witness %tuple.type.dab [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .OverloadADL = %OverloadADL
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.35e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b3f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.243)]
// CHECK:STDOUT:   %Core.import_ref.c55: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.4ae) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.537)]
// CHECK:STDOUT:   %Core.import_ref.983: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.7d5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ce2)]
// CHECK:STDOUT:   %Core.import_ref.77c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.227) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.272)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.35e, %Core.import_ref.c55, %Core.import_ref.983, %Core.import_ref.77c, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.ff7: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.ff7), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.20e: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.a75) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.309)]
// CHECK:STDOUT:   %Core.import_ref.c76: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.134) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.438)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.080 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.20e, %Core.import_ref.c76), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %OverloadADL: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .ValueType = %ValueType.decl
// CHECK:STDOUT:     .MutableAndConstRange = %MutableAndConstRange.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ValueType.decl: type = class_decl @ValueType [concrete = constants.%ValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.29e: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.98d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.2a7)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.f19 = impl_witness_table (%Core.import_ref.29e), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MutableAndConstRange.decl: type = class_decl @MutableAndConstRange [concrete = constants.%MutableAndConstRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc77_17.2: %Iterate_where.type.b9b) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc77_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.8c4)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc77_83.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.c08)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.fa7)]
// CHECK:STDOUT:   %.loc81_41.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc81_41.20 (constants.%.85b)]
// CHECK:STDOUT:   %impl.elem2.loc81_41.2: @TestIterate.%.loc81_41.20 (%.85b) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc81_41.2 (constants.%impl.elem2.bc9)]
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.3: <specific function> = specific_impl_function %impl.elem2.loc81_41.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc81_41.3 (constants.%specific_impl_fn.859)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.df9)]
// CHECK:STDOUT:   %.loc81_41.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc81_41.21 (constants.%.d42)]
// CHECK:STDOUT:   %impl.elem3.loc81_41.2: @TestIterate.%.loc81_41.21 (%.d42) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc81_41.2 (constants.%impl.elem3.908)]
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.4: <specific function> = specific_impl_function %impl.elem3.loc81_41.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc81_41.4 (constants.%specific_impl_fn.453)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc77_83.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.e09 = value_binding_pattern i [concrete = constants.%i.patt.c34]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc77_83.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc81_41.1: @TestIterate.%.loc81_41.20 (%.85b) = impl_witness_access constants.%Iterate.lookup_impl_witness.8c4, element2 [symbolic = %impl.elem2.loc81_41.2 (constants.%impl.elem2.bc9)]
// CHECK:STDOUT:     %bound_method.loc81_41.1: <bound method> = bound_method %r.ref, %impl.elem2.loc81_41.1
// CHECK:STDOUT:     %specific_impl_fn.loc81_41.1: <specific function> = specific_impl_function %impl.elem2.loc81_41.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.c08) [symbolic = %specific_impl_fn.loc81_41.3 (constants.%specific_impl_fn.859)]
// CHECK:STDOUT:     %bound_method.loc81_41.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc81_41.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.8f9) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.8f9) to %var = call %bound_method.loc81_41.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc81_41.1: @TestIterate.%.loc81_41.21 (%.d42) = impl_witness_access constants.%Iterate.lookup_impl_witness.8c4, element3 [symbolic = %impl.elem3.loc81_41.2 (constants.%impl.elem3.908)]
// CHECK:STDOUT:     %bound_method.loc81_41.3: <bound method> = bound_method %r.ref, %impl.elem3.loc81_41.1
// CHECK:STDOUT:     %specific_impl_fn.loc81_41.2: <specific function> = specific_impl_function %impl.elem3.loc81_41.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.c08) [symbolic = %specific_impl_fn.loc81_41.4 (constants.%specific_impl_fn.453)]
// CHECK:STDOUT:     %bound_method.loc81_41.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc81_41.2
// CHECK:STDOUT:     %.loc81_41.1: ref %Optional.f3b = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.f3b to %.loc81_41.1 = call %bound_method.loc81_41.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc81_41.2: ref %Optional.f3b = temporary %.loc81_41.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc81_41.3: %Optional.HasValue.type.ca8 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.ae6) [concrete = constants.%Optional.HasValue.7ba]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.ca8 = name_ref HasValue, %.loc81_41.3 [concrete = constants.%Optional.HasValue.7ba]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc81_41.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.ae6) [concrete = constants.%Optional.HasValue.specific_fn.60c]
// CHECK:STDOUT:     %bound_method.loc81_41.5: <bound method> = bound_method %.loc81_41.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc81_41.4: %Optional.f3b = acquire_value %.loc81_41.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc81_41.5(%.loc81_41.4)
// CHECK:STDOUT:     %.loc81_41.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc81_41.6: bool = converted %Optional.HasValue.call, %.loc81_41.5
// CHECK:STDOUT:     if %.loc81_41.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc81_41.7: %Optional.Get.type.2e5 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.ae6) [concrete = constants.%Optional.Get.c42]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.2e5 = name_ref Get, %.loc81_41.7 [concrete = constants.%Optional.Get.c42]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc81_41.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.ae6) [concrete = constants.%Optional.Get.specific_fn.c74]
// CHECK:STDOUT:     %bound_method.loc81_41.6: <bound method> = bound_method %.loc81_41.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc81_41.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc81_41.9: %Optional.f3b = acquire_value %.loc81_41.2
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
// CHECK:STDOUT:     %Destroy.facet.loc81_41.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.1e9) [concrete = constants.%Destroy.facet.8f6]
// CHECK:STDOUT:     %.loc81_41.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc81_41.1 [concrete = constants.%Destroy.facet.8f6]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.1e9) [concrete = constants.%Destroy.facet.8f6]
// CHECK:STDOUT:     %.loc81_41.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc81_41.2 [concrete = constants.%Destroy.facet.8f6]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc81_41.10)
// CHECK:STDOUT:     %Destroy.facet.loc81_41.3: %Destroy.type = facet_value constants.%Optional.f3b, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.aa3) [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:     %.loc81_41.14: %Destroy.type = converted constants.%Optional.f3b, %Destroy.facet.loc81_41.3 [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.4: %Destroy.type = facet_value constants.%Optional.f3b, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.aa3) [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:     %.loc81_41.15: %Destroy.type = converted constants.%Optional.f3b, %Destroy.facet.loc81_41.4 [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc81_41.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc81_41.5: %Destroy.type = facet_value constants.%Optional.f3b, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.aa3) [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:     %.loc81_41.16: %Destroy.type = converted constants.%Optional.f3b, %Destroy.facet.loc81_41.5 [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.6: %Destroy.type = facet_value constants.%Optional.f3b, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.aa3) [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:     %.loc81_41.17: %Destroy.type = converted constants.%Optional.f3b, %Destroy.facet.loc81_41.6 [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc81_41.2)
// CHECK:STDOUT:     %.loc81_41.18: %Destroy.type = converted constants.%as_type.8f9, constants.%impl.elem1.b49 [symbolic = %impl.elem1 (constants.%impl.elem1.b49)]
// CHECK:STDOUT:     %.loc81_41.19: %Destroy.type = converted constants.%as_type.8f9, constants.%impl.elem1.b49 [symbolic = %impl.elem1 (constants.%impl.elem1.b49)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc81(%self.param: ref %Optional.f3b) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc81_41.1: ref %DefaultOptionalStorage.423 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc81_41.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.423, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.84d) [concrete = constants.%Destroy.facet.609]
// CHECK:STDOUT:   %.loc81_41.2: %Destroy.type = converted constants.%DefaultOptionalStorage.423, %Destroy.facet.loc81_41.1 [concrete = constants.%Destroy.facet.609]
// CHECK:STDOUT:   %Destroy.facet.loc81_41.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.423, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.84d) [concrete = constants.%Destroy.facet.609]
// CHECK:STDOUT:   %.loc81_41.3: %Destroy.type = converted constants.%DefaultOptionalStorage.423, %Destroy.facet.loc81_41.2 [concrete = constants.%Destroy.facet.609]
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
// CHECK:STDOUT:   %impl.elem2: %.f28 = impl_witness_access constants.%Iterate.impl_witness.39b, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.de0]
// CHECK:STDOUT:   %bound_method.loc95_42.1: <bound method> = bound_method %mc.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc95_42.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.9c8) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc95_42.2: <bound method> = bound_method %mc.ref, %specific_fn.loc95_42.1
// CHECK:STDOUT:   %var: ref %tuple.type.dab = var_storage invalid
// CHECK:STDOUT:   %.loc95_40.1: %MutableAndConstRange = acquire_value %mc.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.dab to %var = call %bound_method.loc95_42.2(%.loc95_40.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.e93 = impl_witness_access constants.%Iterate.impl_witness.39b, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.88a]
// CHECK:STDOUT:   %bound_method.loc95_42.3: <bound method> = bound_method %mc.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc95_42.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.9c8) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc95_42.4: <bound method> = bound_method %mc.ref, %specific_fn.loc95_42.2
// CHECK:STDOUT:   %.loc95_42.1: ref %Optional.f3b = temporary_storage
// CHECK:STDOUT:   %.loc95_40.2: %MutableAndConstRange = acquire_value %mc.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.f3b to %.loc95_42.1 = call %bound_method.loc95_42.4(%.loc95_40.2, %var)
// CHECK:STDOUT:   %.loc95_42.2: ref %Optional.f3b = temporary %.loc95_42.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc95_42.3: %Optional.HasValue.type.ca8 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.ae6) [concrete = constants.%Optional.HasValue.7ba]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.ca8 = name_ref HasValue, %.loc95_42.3 [concrete = constants.%Optional.HasValue.7ba]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc95_42.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.ae6) [concrete = constants.%Optional.HasValue.specific_fn.60c]
// CHECK:STDOUT:   %bound_method.loc95_42.5: <bound method> = bound_method %.loc95_42.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc95_42.4: %Optional.f3b = acquire_value %.loc95_42.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc95_42.5(%.loc95_42.4)
// CHECK:STDOUT:   %.loc95_42.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc95_42.6: bool = converted %Optional.HasValue.call, %.loc95_42.5
// CHECK:STDOUT:   if %.loc95_42.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc95_42.7: %Optional.Get.type.2e5 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.ae6) [concrete = constants.%Optional.Get.c42]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.2e5 = name_ref Get, %.loc95_42.7 [concrete = constants.%Optional.Get.c42]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc95_42.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.ae6) [concrete = constants.%Optional.Get.specific_fn.c74]
// CHECK:STDOUT:   %bound_method.loc95_42.6: <bound method> = bound_method %.loc95_42.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc95_42.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:   %.loc95_42.9: %Optional.f3b = acquire_value %.loc95_42.2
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
// CHECK:STDOUT:   %Destroy.facet.loc95_42.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.1e9) [concrete = constants.%Destroy.facet.8f6]
// CHECK:STDOUT:   %.loc95_42.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc95_42.1 [concrete = constants.%Destroy.facet.8f6]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.1e9) [concrete = constants.%Destroy.facet.8f6]
// CHECK:STDOUT:   %.loc95_42.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc95_42.2 [concrete = constants.%Destroy.facet.8f6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc95_42.10)
// CHECK:STDOUT:   %Destroy.facet.loc95_42.3: %Destroy.type = facet_value constants.%Optional.f3b, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.aa3) [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:   %.loc95_42.14: %Destroy.type = converted constants.%Optional.f3b, %Destroy.facet.loc95_42.3 [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.4: %Destroy.type = facet_value constants.%Optional.f3b, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.aa3) [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:   %.loc95_42.15: %Destroy.type = converted constants.%Optional.f3b, %Destroy.facet.loc95_42.4 [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc95_42.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc95_42.5: %Destroy.type = facet_value constants.%Optional.f3b, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.aa3) [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:   %.loc95_42.16: %Destroy.type = converted constants.%Optional.f3b, %Destroy.facet.loc95_42.5 [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.6: %Destroy.type = facet_value constants.%Optional.f3b, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.aa3) [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:   %.loc95_42.17: %Destroy.type = converted constants.%Optional.f3b, %Destroy.facet.loc95_42.6 [concrete = constants.%Destroy.facet.0dd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc95_42.2)
// CHECK:STDOUT:   %Destroy.facet.loc95_42.7: %Destroy.type = facet_value constants.%tuple.type.dab, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.b2d) [concrete = constants.%Destroy.facet.7ac]
// CHECK:STDOUT:   %.loc95_42.18: %Destroy.type = converted constants.%tuple.type.dab, %Destroy.facet.loc95_42.7 [concrete = constants.%Destroy.facet.7ac]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.8: %Destroy.type = facet_value constants.%tuple.type.dab, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.b2d) [concrete = constants.%Destroy.facet.7ac]
// CHECK:STDOUT:   %.loc95_42.19: %Destroy.type = converted constants.%tuple.type.dab, %Destroy.facet.loc95_42.8 [concrete = constants.%Destroy.facet.7ac]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc77_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc77_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc77_83.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2fc
// CHECK:STDOUT:   %r.param_patt.loc77_81.2 => constants.%r.param_patt.3af
// CHECK:STDOUT:   %r.patt.loc77_81.2 => constants.%r.patt.3b7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.7fe) {
// CHECK:STDOUT:   %R.patt.loc77_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc77_17.1 => constants.%facet_value.7fe
// CHECK:STDOUT:   %R.as_type.loc77_83.1 => constants.%MutableAndConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.fdb
// CHECK:STDOUT:   %r.param_patt.loc77_81.2 => constants.%r.param_patt.3a6
// CHECK:STDOUT:   %r.patt.loc77_81.2 => constants.%r.patt.403
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc77 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.39b
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.b6f
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.4aa
// CHECK:STDOUT:   %.loc81_41.20 => constants.%.f28
// CHECK:STDOUT:   %impl.elem2.loc81_41.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.de0
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.7ac
// CHECK:STDOUT:   %as_type => constants.%tuple.type.dab
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.2cb
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.00b
// CHECK:STDOUT:   %.loc81_41.21 => constants.%.e93
// CHECK:STDOUT:   %impl.elem3.loc81_41.2 => constants.%T.as_type.as.Iterate.impl.Next.88a
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.120
// CHECK:STDOUT: }
// CHECK:STDOUT:
