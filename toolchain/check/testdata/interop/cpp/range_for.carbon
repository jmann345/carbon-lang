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
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.1: type = fn_type @DestroyImpl.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.1: %DestroyImpl.WithSelf.Op.type.dc99b6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.1: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.1), @DestroyImpl [concrete]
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
// CHECK:STDOUT:   %facet_value.0dd: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.1, %custom_witness.07e1bc.1, %Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.4c9: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.0dd> [concrete]
// CHECK:STDOUT:   %pattern_type.179: type = pattern_type %Iterate_where.type.4c9 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.179 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.4c9 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.a64: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.1cd: %pattern_type.a64 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.3a6: %pattern_type.a64 = wrapper_binding_pattern r, %r.param_patt.1cd [symbolic]
// CHECK:STDOUT:   %facet_type.e61: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.f670f2.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.776: %facet_type.e61 = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.021: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.776) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.c43: %From.as_type.as.ImplicitAs.impl.Convert.type.021 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.9fe: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.c51: %Int.as.AnyInt.impl.AsInt.type.9fe = struct_value () [symbolic]
// CHECK:STDOUT:   %i.patt.dd2: %pattern_type.d94 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.b72: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.41b: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.b72) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.819: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.41b) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.359: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.41b) [symbolic]
// CHECK:STDOUT:   %.cf9: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.819, %Iterate.facet.41b [symbolic]
// CHECK:STDOUT:   %impl.elem2.589: %.cf9 = impl_witness_access %Iterate.lookup_impl_witness.b72, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.a9d: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.b72, element1 [symbolic]
// CHECK:STDOUT:   %as_type.85b: type = facet_access_type %impl.elem1.a9d [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.181: <specific function> = specific_impl_function %impl.elem2.589, @Iterate.WithSelf.NewCursor(%Iterate.facet.41b) [symbolic]
// CHECK:STDOUT:   %.6bd: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.359, %Iterate.facet.41b [symbolic]
// CHECK:STDOUT:   %impl.elem3.958: %.6bd = impl_witness_access %Iterate.lookup_impl_witness.b72, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.29b: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.0dd) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c99: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.0dd) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.1c0: %Destroy.type = facet_value %DefaultOptionalStorage.29b, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.c99) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.bb2: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.0dd) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.ada: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.bb2) [concrete]
// CHECK:STDOUT:   %Optional.a52: type = class_type @Optional, @Optional(%OptionalStorage.facet.ada) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.a48: <specific function> = specific_impl_function %impl.elem3.958, @Iterate.WithSelf.Next(%Iterate.facet.41b) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.bd0: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.ada) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.17f: %Optional.HasValue.type.bd0 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.272: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.ada) [concrete]
// CHECK:STDOUT:   %Optional.Get.a7c: %Optional.Get.type.272 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.26d: <specific function> = specific_function %Optional.HasValue.17f, @Optional.HasValue(%OptionalStorage.facet.ada) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.6d0: <specific function> = specific_function %Optional.Get.a7c, @Optional.Get(%OptionalStorage.facet.ada) [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc34 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.7: type = fn_type @DestroyImpl.WithSelf.Op.loc34 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.7: %DestroyImpl.WithSelf.Op.type.dc99b6.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.7: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.7), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.6a9: %Destroy.type = facet_value %Optional.a52, (%custom_witness.d60edf.8, %custom_witness.07e1bc.7) [concrete]
// CHECK:STDOUT:   %MutableRange: type = class_type @MutableRange [concrete]
// CHECK:STDOUT:   %pattern_type.e63: type = pattern_type %MutableRange [concrete]
// CHECK:STDOUT:   %ConstRange: type = class_type @ConstRange [concrete]
// CHECK:STDOUT:   %pattern_type.0ba: type = pattern_type %ConstRange [concrete]
// CHECK:STDOUT:   %.26519c.1: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.1: <witness> = complete_type_witness %.26519c.1 [concrete]
// CHECK:STDOUT:   %.26519c.2: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.2: <witness> = complete_type_witness %.26519c.2 [concrete]
// CHECK:STDOUT:   %Iterator.c86: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %MutableRange.Begin.type: type = fn_type @MutableRange.Begin [concrete]
// CHECK:STDOUT:   %MutableRange.Begin: %MutableRange.Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %MutableRange.End.type: type = fn_type @MutableRange.End [concrete]
// CHECK:STDOUT:   %MutableRange.End: %MutableRange.End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.c6a: <witness> = custom_witness (%Iterator.c86, %Iterator.c86, %MutableRange.Begin, %MutableRange.End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.type.e2e: type = fn_type @Iterator.cpp_destructor.1 [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.0c9: %Iterator.cpp_destructor.type.e2e = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.6f2: <witness> = custom_witness (%Iterator.cpp_destructor.0c9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.8: type = fn_type @DestroyImpl.WithSelf.Op.loc41 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.8: %DestroyImpl.WithSelf.Op.type.dc99b6.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.8: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.8), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.119fc5.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.645a90.1: %Iterator.Op.type.119fc5.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b95: <witness> = custom_witness (%i32, %Iterator.Op.645a90.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.119fc5.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.645a90.2: %Iterator.Op.type.119fc5.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.f56: <witness> = custom_witness (%Iterator.Op.645a90.2), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.1: type = fn_type @Equal.1 [concrete]
// CHECK:STDOUT:   %Equal.285b15.1: %Equal.type.ca8475.1 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.1: type = fn_type @NotEqual.1 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.1: %NotEqual.type.53d9ee.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.dbd: <witness> = custom_witness (%Equal.285b15.1, %NotEqual.119263.1), @EqWith, @EqWith(%Iterator.c86) [concrete]
// CHECK:STDOUT:   %facet_value.68c: %CppRange_where.type.4d3 = facet_value %MutableRange, (%custom_witness.6f2, %custom_witness.07e1bc.8, %custom_witness.d60edf.1, %custom_witness.07e1bc.1, %Copy.impl_witness.2b9, %custom_witness.6f2, %custom_witness.07e1bc.8, %custom_witness.b95, %custom_witness.f56, %custom_witness.dbd, %custom_witness.c6a) [concrete]
// CHECK:STDOUT:   %tuple.type.b54: type = tuple_type (%Iterator.c86, %Iterator.c86) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.9: type = fn_type @DestroyImpl.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.9: %DestroyImpl.WithSelf.Op.type.dc99b6.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.9: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.9), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.2dd: %Destroy.type = facet_value %tuple.type.b54, (%custom_witness.d60edf.9, %custom_witness.07e1bc.9) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.9ee: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.68c) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.149: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.68c) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.5cf: %T.as_type.as.Iterate.impl.NewCursor.type.149 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.810: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.68c) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.130: %T.as_type.as.Iterate.impl.Next.type.810 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.642: %Iterate_where.type.4c9 = facet_value %MutableRange, (%Iterate.impl_witness.9ee) [concrete]
// CHECK:STDOUT:   %r.param_patt.c79: %pattern_type.e63 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.94f: %pattern_type.e63 = wrapper_binding_pattern r, %r.param_patt.c79 [concrete]
// CHECK:STDOUT:   %Iterator.0e9: type = class_type @Iterator.2 [concrete]
// CHECK:STDOUT:   %ConstRange.Begin.type: type = fn_type @ConstRange.Begin [concrete]
// CHECK:STDOUT:   %ConstRange.Begin: %ConstRange.Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %ConstRange.End.type: type = fn_type @ConstRange.End [concrete]
// CHECK:STDOUT:   %ConstRange.End: %ConstRange.End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.1cd: <witness> = custom_witness (%Iterator.0e9, %Iterator.0e9, %ConstRange.Begin, %ConstRange.End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.type.13f: type = fn_type @Iterator.cpp_destructor.2 [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.a28: %Iterator.cpp_destructor.type.13f = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a39: <witness> = custom_witness (%Iterator.cpp_destructor.a28), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.10: type = fn_type @DestroyImpl.WithSelf.Op.loc42 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.10: %DestroyImpl.WithSelf.Op.type.dc99b6.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.10: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.10), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.7ff32b.1: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.5c17c4.1: %Iterator.Op.type.7ff32b.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.373: <witness> = custom_witness (%i32, %Iterator.Op.5c17c4.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.7ff32b.2: type = fn_type @Iterator.Op.4 [concrete]
// CHECK:STDOUT:   %Iterator.Op.5c17c4.2: %Iterator.Op.type.7ff32b.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b7a: <witness> = custom_witness (%Iterator.Op.5c17c4.2), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.2: type = fn_type @Equal.2 [concrete]
// CHECK:STDOUT:   %Equal.285b15.2: %Equal.type.ca8475.2 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.2: type = fn_type @NotEqual.2 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.2: %NotEqual.type.53d9ee.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b01: <witness> = custom_witness (%Equal.285b15.2, %NotEqual.119263.2), @EqWith, @EqWith(%Iterator.0e9) [concrete]
// CHECK:STDOUT:   %facet_value.6fa: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.a39, %custom_witness.07e1bc.10, %custom_witness.d60edf.1, %custom_witness.07e1bc.1, %Copy.impl_witness.2b9, %custom_witness.a39, %custom_witness.07e1bc.10, %custom_witness.373, %custom_witness.b7a, %custom_witness.b01, %custom_witness.1cd) [concrete]
// CHECK:STDOUT:   %tuple.type.4be: type = tuple_type (%Iterator.0e9, %Iterator.0e9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.11: type = fn_type @DestroyImpl.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.11: %DestroyImpl.WithSelf.Op.type.dc99b6.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.11: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.11), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.e772: %Destroy.type = facet_value %tuple.type.4be, (%custom_witness.d60edf.10, %custom_witness.07e1bc.11) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.63e: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.6fa) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.43d: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.6fa) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.724: %T.as_type.as.Iterate.impl.NewCursor.type.43d = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.e6d: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.6fa) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.db1: %T.as_type.as.Iterate.impl.Next.type.e6d = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.87e: %Iterate_where.type.4c9 = facet_value %ConstRange, (%Iterate.impl_witness.63e) [concrete]
// CHECK:STDOUT:   %r.param_patt.83e: %pattern_type.0ba = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.c21: %pattern_type.0ba = wrapper_binding_pattern r, %r.param_patt.83e [concrete]
// CHECK:STDOUT:   %Iterate.facet.432: %Iterate.type = facet_value %MutableRange, (%Iterate.impl_witness.9ee) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.a2b: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.432) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.11a: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.432) [concrete]
// CHECK:STDOUT:   %.455: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.a2b, %Iterate.facet.432 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.655: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.5cf, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.68c) [concrete]
// CHECK:STDOUT:   %.1e0: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.11a, %Iterate.facet.432 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.6dd: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.130, @T.as_type.as.Iterate.impl.Next(%facet_value.68c) [concrete]
// CHECK:STDOUT:   %Iterate.facet.847: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.63e) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.7c2: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.847) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.2e5: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.847) [concrete]
// CHECK:STDOUT:   %.497: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.7c2, %Iterate.facet.847 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.bbe: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.724, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.6fa) [concrete]
// CHECK:STDOUT:   %.649: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.2e5, %Iterate.facet.847 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.831: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.db1, @T.as_type.as.Iterate.impl.Next(%facet_value.6fa) [concrete]
// CHECK:STDOUT:   %complete_type.26d: <witness> = complete_type_witness %tuple.type.b54 [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.8a6: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.2dd) [concrete]
// CHECK:STDOUT:   %complete_type.933: <witness> = complete_type_witness %tuple.type.4be [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.896: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.e772) [concrete]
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
// CHECK:STDOUT: generic fn @TestIterate(%R.loc30_17.2: %Iterate_where.type.4c9) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc30_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.b72)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc30_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.41b)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.819)]
// CHECK:STDOUT:   %.loc34_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc34_19.17 (constants.%.cf9)]
// CHECK:STDOUT:   %impl.elem2.loc34_19.2: @TestIterate.%.loc34_19.17 (%.cf9) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc34_19.2 (constants.%impl.elem2.589)]
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3: <specific function> = specific_impl_function %impl.elem2.loc34_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc34_19.3 (constants.%specific_impl_fn.181)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.359)]
// CHECK:STDOUT:   %.loc34_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc34_19.18 (constants.%.6bd)]
// CHECK:STDOUT:   %impl.elem3.loc34_19.2: @TestIterate.%.loc34_19.18 (%.6bd) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc34_19.2 (constants.%impl.elem3.958)]
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4: <specific function> = specific_impl_function %impl.elem3.loc34_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc34_19.4 (constants.%specific_impl_fn.a48)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc30_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.d94 = value_binding_pattern i [concrete = constants.%i.patt.dd2]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc30_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc34_19.1: @TestIterate.%.loc34_19.17 (%.cf9) = impl_witness_access constants.%Iterate.lookup_impl_witness.b72, element2 [symbolic = %impl.elem2.loc34_19.2 (constants.%impl.elem2.589)]
// CHECK:STDOUT:     %bound_method.loc34_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc34_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc34_19.1: <specific function> = specific_impl_function %impl.elem2.loc34_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.41b) [symbolic = %specific_impl_fn.loc34_19.3 (constants.%specific_impl_fn.181)]
// CHECK:STDOUT:     %bound_method.loc34_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc34_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.85b) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.85b) to %var = call %bound_method.loc34_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc34_19.1: @TestIterate.%.loc34_19.18 (%.6bd) = impl_witness_access constants.%Iterate.lookup_impl_witness.b72, element3 [symbolic = %impl.elem3.loc34_19.2 (constants.%impl.elem3.958)]
// CHECK:STDOUT:     %bound_method.loc34_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc34_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc34_19.2: <specific function> = specific_impl_function %impl.elem3.loc34_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.41b) [symbolic = %specific_impl_fn.loc34_19.4 (constants.%specific_impl_fn.a48)]
// CHECK:STDOUT:     %bound_method.loc34_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc34_19.2
// CHECK:STDOUT:     %.loc34_19.1: ref %Optional.a52 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.a52 to %.loc34_19.1 = call %bound_method.loc34_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc34_19.2: ref %Optional.a52 = temporary %.loc34_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc34_19.3: %Optional.HasValue.type.bd0 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.HasValue.17f]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.bd0 = name_ref HasValue, %.loc34_19.3 [concrete = constants.%Optional.HasValue.17f]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc34_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.HasValue.specific_fn.26d]
// CHECK:STDOUT:     %bound_method.loc34_19.5: <bound method> = bound_method %.loc34_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc34_19.4: %Optional.a52 = acquire_value %.loc34_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc34_19.5(%.loc34_19.4)
// CHECK:STDOUT:     %.loc34_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc34_19.6: bool = converted %Optional.HasValue.call, %.loc34_19.5
// CHECK:STDOUT:     if %.loc34_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc34_19.7: %Optional.Get.type.272 = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.Get.a7c]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.272 = name_ref Get, %.loc34_19.7 [concrete = constants.%Optional.Get.a7c]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc34_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.Get.specific_fn.6d0]
// CHECK:STDOUT:     %bound_method.loc34_19.6: <bound method> = bound_method %.loc34_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc34_19.8: %Optional.a52 = acquire_value %.loc34_19.2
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
// CHECK:STDOUT:     %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:     %.loc34_19.11: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:     %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:     %.loc34_19.12: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc34_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc34_19.3: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:     %.loc34_19.13: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc34_19.3 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:     %Destroy.facet.loc34_19.4: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:     %.loc34_19.14: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc34_19.4 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc34_19.2)
// CHECK:STDOUT:     %.loc34_19.15: %Destroy.type = converted constants.%as_type.85b, constants.%impl.elem1.a9d [symbolic = %impl.elem1 (constants.%impl.elem1.a9d)]
// CHECK:STDOUT:     %.loc34_19.16: %Destroy.type = converted constants.%as_type.85b, constants.%impl.elem1.a9d [symbolic = %impl.elem1 (constants.%impl.elem1.a9d)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34(%self.param: ref %Optional.a52) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc34_19.1: ref %DefaultOptionalStorage.29b = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.29b, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.c99) [concrete = constants.%Destroy.facet.1c0]
// CHECK:STDOUT:   %.loc34_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.29b, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.1c0]
// CHECK:STDOUT:   %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.29b, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.c99) [concrete = constants.%Destroy.facet.1c0]
// CHECK:STDOUT:   %.loc34_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.29b, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.1c0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc34_19.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc34(%self.param: ref %Optional.a52) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%m.param: ref %MutableRange, %c.param: %ConstRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc49: %pattern_type.d94 = value_binding_pattern i [concrete = constants.%i.patt.dd2]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %m.ref: ref %MutableRange = name_ref m, %m
// CHECK:STDOUT:   %impl.elem2.loc49: %.455 = impl_witness_access constants.%Iterate.impl_witness.9ee, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.5cf]
// CHECK:STDOUT:   %bound_method.loc49_19.1: <bound method> = bound_method %m.ref, %impl.elem2.loc49
// CHECK:STDOUT:   %specific_fn.loc49_19.1: <specific function> = specific_function %impl.elem2.loc49, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.68c) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.655]
// CHECK:STDOUT:   %bound_method.loc49_19.2: <bound method> = bound_method %m.ref, %specific_fn.loc49_19.1
// CHECK:STDOUT:   %var.loc49: ref %tuple.type.b54 = var_storage invalid
// CHECK:STDOUT:   %.loc49_18.1: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc49: init %tuple.type.b54 to %var.loc49 = call %bound_method.loc49_19.2(%.loc49_18.1)
// CHECK:STDOUT:   assign %var.loc49, %T.as_type.as.Iterate.impl.NewCursor.call.loc49
// CHECK:STDOUT:   br !for.next.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc49:
// CHECK:STDOUT:   %impl.elem3.loc49: %.1e0 = impl_witness_access constants.%Iterate.impl_witness.9ee, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.130]
// CHECK:STDOUT:   %bound_method.loc49_19.3: <bound method> = bound_method %m.ref, %impl.elem3.loc49
// CHECK:STDOUT:   %specific_fn.loc49_19.2: <specific function> = specific_function %impl.elem3.loc49, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.68c) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.6dd]
// CHECK:STDOUT:   %bound_method.loc49_19.4: <bound method> = bound_method %m.ref, %specific_fn.loc49_19.2
// CHECK:STDOUT:   %.loc49_19.1: ref %Optional.a52 = temporary_storage
// CHECK:STDOUT:   %.loc49_18.2: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc49: init %Optional.a52 to %.loc49_19.1 = call %bound_method.loc49_19.4(%.loc49_18.2, %var.loc49)
// CHECK:STDOUT:   %.loc49_19.2: ref %Optional.a52 = temporary %.loc49_19.1, %T.as_type.as.Iterate.impl.Next.call.loc49
// CHECK:STDOUT:   %.loc49_19.3: %Optional.HasValue.type.bd0 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.HasValue.17f]
// CHECK:STDOUT:   %HasValue.ref.loc49: %Optional.HasValue.type.bd0 = name_ref HasValue, %.loc49_19.3 [concrete = constants.%Optional.HasValue.17f]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc49: <bound method> = bound_method %.loc49_19.2, %HasValue.ref.loc49
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc49: <specific function> = specific_function %HasValue.ref.loc49, @Optional.HasValue(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.HasValue.specific_fn.26d]
// CHECK:STDOUT:   %bound_method.loc49_19.5: <bound method> = bound_method %.loc49_19.2, %Optional.HasValue.specific_fn.loc49
// CHECK:STDOUT:   %.loc49_19.4: %Optional.a52 = acquire_value %.loc49_19.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc49: init bool = call %bound_method.loc49_19.5(%.loc49_19.4)
// CHECK:STDOUT:   %.loc49_19.5: bool = value_of_initializer %Optional.HasValue.call.loc49
// CHECK:STDOUT:   %.loc49_19.6: bool = converted %Optional.HasValue.call.loc49, %.loc49_19.5
// CHECK:STDOUT:   if %.loc49_19.6 br !for.body.loc49 else br !for.done.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc49:
// CHECK:STDOUT:   %.loc49_19.7: %Optional.Get.type.272 = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.Get.a7c]
// CHECK:STDOUT:   %Get.ref.loc49: %Optional.Get.type.272 = name_ref Get, %.loc49_19.7 [concrete = constants.%Optional.Get.a7c]
// CHECK:STDOUT:   %Optional.Get.bound.loc49: <bound method> = bound_method %.loc49_19.2, %Get.ref.loc49
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc49: <specific function> = specific_function %Get.ref.loc49, @Optional.Get(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.Get.specific_fn.6d0]
// CHECK:STDOUT:   %bound_method.loc49_19.6: <bound method> = bound_method %.loc49_19.2, %Optional.Get.specific_fn.loc49
// CHECK:STDOUT:   %.loc49_19.8: %Optional.a52 = acquire_value %.loc49_19.2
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
// CHECK:STDOUT:   %Destroy.facet.loc49_19.1: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %.loc49_19.11: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc49_19.1 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.2: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %.loc49_19.12: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc49_19.2 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc49_19.2)
// CHECK:STDOUT:   br !for.next.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc49:
// CHECK:STDOUT:   %Destroy.facet.loc49_19.3: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %.loc49_19.13: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc49_19.3 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.4: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %.loc49_19.14: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc49_19.4 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc49_19.2)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc55: %pattern_type.d94 = value_binding_pattern i [concrete = constants.%i.patt.dd2]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %ConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2.loc55: %.497 = impl_witness_access constants.%Iterate.impl_witness.63e, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.724]
// CHECK:STDOUT:   %bound_method.loc55_19.1: <bound method> = bound_method %c.ref, %impl.elem2.loc55
// CHECK:STDOUT:   %specific_fn.loc55_19.1: <specific function> = specific_function %impl.elem2.loc55, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.6fa) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.bbe]
// CHECK:STDOUT:   %bound_method.loc55_19.2: <bound method> = bound_method %c.ref, %specific_fn.loc55_19.1
// CHECK:STDOUT:   %var.loc55: ref %tuple.type.4be = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc55: init %tuple.type.4be to %var.loc55 = call %bound_method.loc55_19.2(%c.ref)
// CHECK:STDOUT:   assign %var.loc55, %T.as_type.as.Iterate.impl.NewCursor.call.loc55
// CHECK:STDOUT:   br !for.next.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc55:
// CHECK:STDOUT:   %impl.elem3.loc55: %.649 = impl_witness_access constants.%Iterate.impl_witness.63e, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.db1]
// CHECK:STDOUT:   %bound_method.loc55_19.3: <bound method> = bound_method %c.ref, %impl.elem3.loc55
// CHECK:STDOUT:   %specific_fn.loc55_19.2: <specific function> = specific_function %impl.elem3.loc55, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.6fa) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.831]
// CHECK:STDOUT:   %bound_method.loc55_19.4: <bound method> = bound_method %c.ref, %specific_fn.loc55_19.2
// CHECK:STDOUT:   %.loc55_19.1: ref %Optional.a52 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc55: init %Optional.a52 to %.loc55_19.1 = call %bound_method.loc55_19.4(%c.ref, %var.loc55)
// CHECK:STDOUT:   %.loc55_19.2: ref %Optional.a52 = temporary %.loc55_19.1, %T.as_type.as.Iterate.impl.Next.call.loc55
// CHECK:STDOUT:   %.loc55_19.3: %Optional.HasValue.type.bd0 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.HasValue.17f]
// CHECK:STDOUT:   %HasValue.ref.loc55: %Optional.HasValue.type.bd0 = name_ref HasValue, %.loc55_19.3 [concrete = constants.%Optional.HasValue.17f]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc55: <bound method> = bound_method %.loc55_19.2, %HasValue.ref.loc55
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc55: <specific function> = specific_function %HasValue.ref.loc55, @Optional.HasValue(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.HasValue.specific_fn.26d]
// CHECK:STDOUT:   %bound_method.loc55_19.5: <bound method> = bound_method %.loc55_19.2, %Optional.HasValue.specific_fn.loc55
// CHECK:STDOUT:   %.loc55_19.4: %Optional.a52 = acquire_value %.loc55_19.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc55: init bool = call %bound_method.loc55_19.5(%.loc55_19.4)
// CHECK:STDOUT:   %.loc55_19.5: bool = value_of_initializer %Optional.HasValue.call.loc55
// CHECK:STDOUT:   %.loc55_19.6: bool = converted %Optional.HasValue.call.loc55, %.loc55_19.5
// CHECK:STDOUT:   if %.loc55_19.6 br !for.body.loc55 else br !for.done.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc55:
// CHECK:STDOUT:   %.loc55_19.7: %Optional.Get.type.272 = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.Get.a7c]
// CHECK:STDOUT:   %Get.ref.loc55: %Optional.Get.type.272 = name_ref Get, %.loc55_19.7 [concrete = constants.%Optional.Get.a7c]
// CHECK:STDOUT:   %Optional.Get.bound.loc55: <bound method> = bound_method %.loc55_19.2, %Get.ref.loc55
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc55: <specific function> = specific_function %Get.ref.loc55, @Optional.Get(constants.%OptionalStorage.facet.ada) [concrete = constants.%Optional.Get.specific_fn.6d0]
// CHECK:STDOUT:   %bound_method.loc55_19.6: <bound method> = bound_method %.loc55_19.2, %Optional.Get.specific_fn.loc55
// CHECK:STDOUT:   %.loc55_19.8: %Optional.a52 = acquire_value %.loc55_19.2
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
// CHECK:STDOUT:   %Destroy.facet.loc55_19.1: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %.loc55_19.11: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc55_19.1 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.2: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %.loc55_19.12: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc55_19.2 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc55_19.2)
// CHECK:STDOUT:   br !for.next.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc55:
// CHECK:STDOUT:   %Destroy.facet.loc55_19.3: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %.loc55_19.13: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc55_19.3 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.4: %Destroy.type = facet_value constants.%Optional.a52, (constants.%custom_witness.d60edf.8, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   %.loc55_19.14: %Destroy.type = converted constants.%Optional.a52, %Destroy.facet.loc55_19.4 [concrete = constants.%Destroy.facet.6a9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc55_19.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a64
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.1cd
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.3a6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.642) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%facet_value.642
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%MutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e63
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.c79
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.94f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc30 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.9ee
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.432
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.a2b
// CHECK:STDOUT:   %.loc34_19.17 => constants.%.455
// CHECK:STDOUT:   %impl.elem2.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.5cf
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.655
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.2dd
// CHECK:STDOUT:   %as_type => constants.%tuple.type.b54
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.26d
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.11a
// CHECK:STDOUT:   %.loc34_19.18 => constants.%.1e0
// CHECK:STDOUT:   %impl.elem3.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.Next.130
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.6dd
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.8a6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.87e) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%facet_value.87e
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.0ba
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.83e
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.c21
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc30 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.63e
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.847
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.7c2
// CHECK:STDOUT:   %.loc34_19.17 => constants.%.497
// CHECK:STDOUT:   %impl.elem2.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.724
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.bbe
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.e772
// CHECK:STDOUT:   %as_type => constants.%tuple.type.4be
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.933
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.2e5
// CHECK:STDOUT:   %.loc34_19.18 => constants.%.649
// CHECK:STDOUT:   %impl.elem3.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.Next.db1
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.831
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.896
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- methods_return_different_types.carbon = $methods_return_different_types
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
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
// CHECK:STDOUT:   %pattern_type.149: type = pattern_type %DiffValueType [concrete]
// CHECK:STDOUT:   %DiffValueType.cpp_destructor.type: type = fn_type @DiffValueType.cpp_destructor [concrete]
// CHECK:STDOUT:   %DiffValueType.cpp_destructor: %DiffValueType.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ef0: <witness> = custom_witness (%DiffValueType.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.3: type = fn_type @DestroyImpl.WithSelf.Op.loc40_56 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.3: %DestroyImpl.WithSelf.Op.type.dc99b6.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.3: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.3), @DestroyImpl [concrete]
// CHECK:STDOUT:   %const.879: type = const_type %DiffValueType [concrete]
// CHECK:STDOUT:   %ptr.816: type = ptr_type %const.879 [concrete]
// CHECK:STDOUT:   %ptr.cd0: type = ptr_type %DiffValueType [concrete]
// CHECK:STDOUT:   %DiffValueType.Op.type: type = fn_type @DiffValueType.Op [concrete]
// CHECK:STDOUT:   %DiffValueType.Op: %DiffValueType.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3a1: <witness> = custom_witness (%DiffValueType.Op), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.0f7: %facet_type.130 = facet_value %DiffValueType, (%custom_witness.ef0, %custom_witness.07e1bc.3, %custom_witness.3a1) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.571: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.0f7> [concrete]
// CHECK:STDOUT:   %pattern_type.3a9: type = pattern_type %Iterate_where.type.571 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.3a9 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.571 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.6cb: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.patt.842: %pattern_type.6cb = ref_binding_pattern r [symbolic]
// CHECK:STDOUT:   %r.param_patt.8cf: %pattern_type.6cb = var_param_pattern %r.patt.842 [symbolic]
// CHECK:STDOUT:   %i.patt.ec6: %pattern_type.149 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.088: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.5b6: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.088) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.5fb: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.5b6) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.491: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.5b6) [symbolic]
// CHECK:STDOUT:   %.d953: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.5fb, %Iterate.facet.5b6 [symbolic]
// CHECK:STDOUT:   %impl.elem2.6d0: %.d953 = impl_witness_access %Iterate.lookup_impl_witness.088, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.1da: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.088, element1 [symbolic]
// CHECK:STDOUT:   %as_type.3b0: type = facet_access_type %impl.elem1.1da [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.114: <specific function> = specific_impl_function %impl.elem2.6d0, @Iterate.WithSelf.NewCursor(%Iterate.facet.5b6) [symbolic]
// CHECK:STDOUT:   %.9b7: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.491, %Iterate.facet.5b6 [symbolic]
// CHECK:STDOUT:   %impl.elem3.b56: %.9b7 = impl_witness_access %Iterate.lookup_impl_witness.088, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.a15: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.0f7) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e71: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.0f7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.6: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.6: %SubobjectDestroy.WithSelf.Op.type.2cb159.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.b8a: %Destroy.type = facet_value %DefaultOptionalStorage.a15, (%custom_witness.d60edf.6, %DestroyImpl.impl_witness.e71) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.42c: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.0f7) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.827: %OptionalStorage.type = facet_value %DiffValueType, (%OptionalStorage.impl_witness.42c) [concrete]
// CHECK:STDOUT:   %Optional.313: type = class_type @Optional, @Optional(%OptionalStorage.facet.827) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.1b1: <specific function> = specific_impl_function %impl.elem3.b56, @Iterate.WithSelf.Next(%Iterate.facet.5b6) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.834: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.827) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.6d1: %Optional.HasValue.type.834 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.974: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.827) [concrete]
// CHECK:STDOUT:   %Optional.Get.6dc: %Optional.Get.type.974 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.edb: <specific function> = specific_function %Optional.HasValue.6d1, @Optional.HasValue(%OptionalStorage.facet.827) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.2d9: <specific function> = specific_function %Optional.Get.6dc, @Optional.Get(%OptionalStorage.facet.827) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc44 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.7: type = fn_type @DestroyImpl.WithSelf.Op.loc44 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.7: %DestroyImpl.WithSelf.Op.type.dc99b6.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.7: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.7), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.1e8: %Destroy.type = facet_value %Optional.313, (%custom_witness.d60edf.7, %custom_witness.07e1bc.7) [concrete]
// CHECK:STDOUT:   %DiffMutableRange: type = class_type @DiffMutableRange [concrete]
// CHECK:STDOUT:   %pattern_type.611: type = pattern_type %DiffMutableRange [concrete]
// CHECK:STDOUT:   %DiffConstRange: type = class_type @DiffConstRange [concrete]
// CHECK:STDOUT:   %pattern_type.7dd: type = pattern_type %DiffConstRange [concrete]
// CHECK:STDOUT:   %.26519c.2: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.2: <witness> = complete_type_witness %.26519c.2 [concrete]
// CHECK:STDOUT:   %.26519c.3: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.3: <witness> = complete_type_witness %.26519c.3 [concrete]
// CHECK:STDOUT:   %Iterator.8c4: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Sentinel.10f: type = class_type @Sentinel.1 [concrete]
// CHECK:STDOUT:   %DiffMutableRange.Begin.type: type = fn_type @DiffMutableRange.Begin [concrete]
// CHECK:STDOUT:   %DiffMutableRange.Begin: %DiffMutableRange.Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %DiffMutableRange.End.type: type = fn_type @DiffMutableRange.End [concrete]
// CHECK:STDOUT:   %DiffMutableRange.End: %DiffMutableRange.End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.17c: <witness> = custom_witness (%Iterator.8c4, %Sentinel.10f, %DiffMutableRange.Begin, %DiffMutableRange.End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Sentinel.cpp_destructor.type.e3b: type = fn_type @Sentinel.cpp_destructor.1 [concrete]
// CHECK:STDOUT:   %Sentinel.cpp_destructor.147: %Sentinel.cpp_destructor.type.e3b = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.4af: <witness> = custom_witness (%Sentinel.cpp_destructor.147), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.8: type = fn_type @DestroyImpl.WithSelf.Op.loc51_16.1 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.8: %DestroyImpl.WithSelf.Op.type.dc99b6.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.8: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.8), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.1: %Iterator.Op.type.52fc60.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ef9: <witness> = custom_witness (%DiffValueType, %Iterator.Op.8264f7.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.type.7c3: type = fn_type @Iterator.cpp_destructor.1 [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.759: %Iterator.cpp_destructor.type.7c3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.4d6: <witness> = custom_witness (%Iterator.cpp_destructor.759), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.9: type = fn_type @DestroyImpl.WithSelf.Op.loc51_16.2 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.9: %DestroyImpl.WithSelf.Op.type.dc99b6.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.9: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.9), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.2: %Iterator.Op.type.52fc60.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5d8: <witness> = custom_witness (%Iterator.Op.8264f7.2), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.1: type = fn_type @Equal.1 [concrete]
// CHECK:STDOUT:   %Equal.285b15.1: %Equal.type.ca8475.1 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.1: type = fn_type @NotEqual.1 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.1: %NotEqual.type.53d9ee.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d609: <witness> = custom_witness (%Equal.285b15.1, %NotEqual.119263.1), @EqWith, @EqWith(%Sentinel.10f) [concrete]
// CHECK:STDOUT:   %facet_value.f34: %CppRange_where.type.4d3 = facet_value %DiffMutableRange, (%custom_witness.4af, %custom_witness.07e1bc.8, %custom_witness.ef0, %custom_witness.07e1bc.3, %custom_witness.3a1, %custom_witness.4d6, %custom_witness.07e1bc.9, %custom_witness.ef9, %custom_witness.5d8, %custom_witness.d609, %custom_witness.17c) [concrete]
// CHECK:STDOUT:   %tuple.type.ae9: type = tuple_type (%Iterator.8c4, %Sentinel.10f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.10: type = fn_type @DestroyImpl.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.10: %DestroyImpl.WithSelf.Op.type.dc99b6.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.10: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.10), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.945: %Destroy.type = facet_value %tuple.type.ae9, (%custom_witness.d60edf.8, %custom_witness.07e1bc.10) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.85c: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.f34) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.978: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.f34) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.d0a: %T.as_type.as.Iterate.impl.NewCursor.type.978 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.b1c: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.f34) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.484: %T.as_type.as.Iterate.impl.Next.type.b1c = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.802: %Iterate_where.type.571 = facet_value %DiffMutableRange, (%Iterate.impl_witness.85c) [concrete]
// CHECK:STDOUT:   %r.patt.5fe: %pattern_type.611 = ref_binding_pattern r [concrete]
// CHECK:STDOUT:   %r.param_patt.a4b: %pattern_type.611 = var_param_pattern %r.patt.5fe [concrete]
// CHECK:STDOUT:   %Iterator.7ad: type = class_type @Iterator.2 [concrete]
// CHECK:STDOUT:   %Sentinel.f0f: type = class_type @Sentinel.2 [concrete]
// CHECK:STDOUT:   %DiffConstRange.Begin.type: type = fn_type @DiffConstRange.Begin [concrete]
// CHECK:STDOUT:   %DiffConstRange.Begin: %DiffConstRange.Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %DiffConstRange.End.type: type = fn_type @DiffConstRange.End [concrete]
// CHECK:STDOUT:   %DiffConstRange.End: %DiffConstRange.End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.c1b: <witness> = custom_witness (%Iterator.7ad, %Sentinel.f0f, %DiffConstRange.Begin, %DiffConstRange.End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Sentinel.cpp_destructor.type.03d: type = fn_type @Sentinel.cpp_destructor.2 [concrete]
// CHECK:STDOUT:   %Sentinel.cpp_destructor.b57: %Sentinel.cpp_destructor.type.03d = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.2d4: <witness> = custom_witness (%Sentinel.cpp_destructor.b57), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.12: type = fn_type @DestroyImpl.WithSelf.Op.loc52_16.1 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.12: %DestroyImpl.WithSelf.Op.type.dc99b6.12 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.12: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.12), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.1: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.1: %Iterator.Op.type.b35306.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bb2: <witness> = custom_witness (%DiffValueType, %Iterator.Op.97003a.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.type.25d: type = fn_type @Iterator.cpp_destructor.2 [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.0e8: %Iterator.cpp_destructor.type.25d = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a77: <witness> = custom_witness (%Iterator.cpp_destructor.0e8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.13: type = fn_type @DestroyImpl.WithSelf.Op.loc52_16.2 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.13: %DestroyImpl.WithSelf.Op.type.dc99b6.13 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.13: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.13), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.2: type = fn_type @Iterator.Op.4 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.2: %Iterator.Op.type.b35306.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0ca: <witness> = custom_witness (%Iterator.Op.97003a.2), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.2: type = fn_type @Equal.2 [concrete]
// CHECK:STDOUT:   %Equal.285b15.2: %Equal.type.ca8475.2 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.2: type = fn_type @NotEqual.2 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.2: %NotEqual.type.53d9ee.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5a2: <witness> = custom_witness (%Equal.285b15.2, %NotEqual.119263.2), @EqWith, @EqWith(%Sentinel.f0f) [concrete]
// CHECK:STDOUT:   %facet_value.5ca: %CppRange_where.type.4d3 = facet_value %DiffConstRange, (%custom_witness.2d4, %custom_witness.07e1bc.12, %custom_witness.ef0, %custom_witness.07e1bc.3, %custom_witness.3a1, %custom_witness.a77, %custom_witness.07e1bc.13, %custom_witness.bb2, %custom_witness.0ca, %custom_witness.5a2, %custom_witness.c1b) [concrete]
// CHECK:STDOUT:   %tuple.type.198: type = tuple_type (%Iterator.7ad, %Sentinel.f0f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.14: type = fn_type @DestroyImpl.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.14: %DestroyImpl.WithSelf.Op.type.dc99b6.14 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.14: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.14), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.68b: %Destroy.type = facet_value %tuple.type.198, (%custom_witness.d60edf.9, %custom_witness.07e1bc.14) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.780: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.5ca) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.412: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.5ca) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.fb6: %T.as_type.as.Iterate.impl.NewCursor.type.412 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.6c2: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.5ca) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.cdc: %T.as_type.as.Iterate.impl.Next.type.6c2 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.ed8: %Iterate_where.type.571 = facet_value %DiffConstRange, (%Iterate.impl_witness.780) [concrete]
// CHECK:STDOUT:   %r.patt.9c0: %pattern_type.7dd = ref_binding_pattern r [concrete]
// CHECK:STDOUT:   %r.param_patt.992: %pattern_type.7dd = var_param_pattern %r.patt.9c0 [concrete]
// CHECK:STDOUT:   %Iterate.facet.f63: %Iterate.type = facet_value %DiffMutableRange, (%Iterate.impl_witness.85c) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.909: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.f63) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.8dd: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.f63) [concrete]
// CHECK:STDOUT:   %.759: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.909, %Iterate.facet.f63 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.169: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.d0a, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.f34) [concrete]
// CHECK:STDOUT:   %.212: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.8dd, %Iterate.facet.f63 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.e3f: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.484, @T.as_type.as.Iterate.impl.Next(%facet_value.f34) [concrete]
// CHECK:STDOUT:   %Iterate.facet.d3e: %Iterate.type = facet_value %DiffConstRange, (%Iterate.impl_witness.780) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.57e: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.d3e) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.0e4: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.d3e) [concrete]
// CHECK:STDOUT:   %.4b3: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.57e, %Iterate.facet.d3e [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.c1f: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.fb6, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.5ca) [concrete]
// CHECK:STDOUT:   %.a13: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.0e4, %Iterate.facet.d3e [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.cde: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.cdc, @T.as_type.as.Iterate.impl.Next(%facet_value.5ca) [concrete]
// CHECK:STDOUT:   %complete_type.34d: <witness> = complete_type_witness %tuple.type.ae9 [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.09d: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.945) [concrete]
// CHECK:STDOUT:   %complete_type.6be: <witness> = complete_type_witness %tuple.type.198 [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.332: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.68b) [concrete]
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
// CHECK:STDOUT: generic fn @TestIterate(%R.loc40_17.2: %Iterate_where.type.571) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc40_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.088)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc40_79.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.5b6)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.5fb)]
// CHECK:STDOUT:   %.loc44_33.18: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc44_33.18 (constants.%.d953)]
// CHECK:STDOUT:   %impl.elem2.loc44_33.2: @TestIterate.%.loc44_33.18 (%.d953) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc44_33.2 (constants.%impl.elem2.6d0)]
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3: <specific function> = specific_impl_function %impl.elem2.loc44_33.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc44_33.3 (constants.%specific_impl_fn.114)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.491)]
// CHECK:STDOUT:   %.loc44_33.19: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc44_33.19 (constants.%.9b7)]
// CHECK:STDOUT:   %impl.elem3.loc44_33.2: @TestIterate.%.loc44_33.19 (%.9b7) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc44_33.2 (constants.%impl.elem3.b56)]
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4: <specific function> = specific_impl_function %impl.elem3.loc44_33.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc44_33.4 (constants.%specific_impl_fn.1b1)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: ref @TestIterate.%R.as_type.loc40_79.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.149 = value_binding_pattern i [concrete = constants.%i.patt.ec6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: ref @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc44_33.1: @TestIterate.%.loc44_33.18 (%.d953) = impl_witness_access constants.%Iterate.lookup_impl_witness.088, element2 [symbolic = %impl.elem2.loc44_33.2 (constants.%impl.elem2.6d0)]
// CHECK:STDOUT:     %bound_method.loc44_33.1: <bound method> = bound_method %r.ref, %impl.elem2.loc44_33.1
// CHECK:STDOUT:     %specific_impl_fn.loc44_33.1: <specific function> = specific_impl_function %impl.elem2.loc44_33.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.5b6) [symbolic = %specific_impl_fn.loc44_33.3 (constants.%specific_impl_fn.114)]
// CHECK:STDOUT:     %bound_method.loc44_33.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc44_33.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.3b0) = var_storage invalid
// CHECK:STDOUT:     %.loc44_32.1: @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.3b0) to %var = call %bound_method.loc44_33.2(%.loc44_32.1)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc44_33.1: @TestIterate.%.loc44_33.19 (%.9b7) = impl_witness_access constants.%Iterate.lookup_impl_witness.088, element3 [symbolic = %impl.elem3.loc44_33.2 (constants.%impl.elem3.b56)]
// CHECK:STDOUT:     %bound_method.loc44_33.3: <bound method> = bound_method %r.ref, %impl.elem3.loc44_33.1
// CHECK:STDOUT:     %specific_impl_fn.loc44_33.2: <specific function> = specific_impl_function %impl.elem3.loc44_33.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.5b6) [symbolic = %specific_impl_fn.loc44_33.4 (constants.%specific_impl_fn.1b1)]
// CHECK:STDOUT:     %bound_method.loc44_33.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc44_33.2
// CHECK:STDOUT:     %.loc44_33.1: ref %Optional.313 = temporary_storage
// CHECK:STDOUT:     %.loc44_32.2: @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.313 to %.loc44_33.1 = call %bound_method.loc44_33.4(%.loc44_32.2, %var)
// CHECK:STDOUT:     %.loc44_33.2: ref %Optional.313 = temporary %.loc44_33.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc44_33.3: %Optional.HasValue.type.834 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.HasValue.6d1]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.834 = name_ref HasValue, %.loc44_33.3 [concrete = constants.%Optional.HasValue.6d1]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc44_33.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.HasValue.specific_fn.edb]
// CHECK:STDOUT:     %bound_method.loc44_33.5: <bound method> = bound_method %.loc44_33.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc44_33.4: %Optional.313 = acquire_value %.loc44_33.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc44_33.5(%.loc44_33.4)
// CHECK:STDOUT:     %.loc44_33.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc44_33.6: bool = converted %Optional.HasValue.call, %.loc44_33.5
// CHECK:STDOUT:     if %.loc44_33.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc44_33.7: %Optional.Get.type.974 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.Get.6dc]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.974 = name_ref Get, %.loc44_33.7 [concrete = constants.%Optional.Get.6dc]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc44_33.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.Get.specific_fn.2d9]
// CHECK:STDOUT:     %bound_method.loc44_33.6: <bound method> = bound_method %.loc44_33.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc44_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:     %.loc44_33.9: %Optional.313 = acquire_value %.loc44_33.2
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
// CHECK:STDOUT:     %Destroy.facet.loc44_33.1: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:     %.loc44_33.12: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc44_33.1 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.2: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:     %.loc44_33.13: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc44_33.2 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc44_33.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc44_33.3: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:     %.loc44_33.14: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc44_33.3 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.4: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:     %.loc44_33.15: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc44_33.4 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc44_33.2)
// CHECK:STDOUT:     %.loc44_33.16: %Destroy.type = converted constants.%as_type.3b0, constants.%impl.elem1.1da [symbolic = %impl.elem1 (constants.%impl.elem1.1da)]
// CHECK:STDOUT:     %.loc44_33.17: %Destroy.type = converted constants.%as_type.3b0, constants.%impl.elem1.1da [symbolic = %impl.elem1 (constants.%impl.elem1.1da)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc44(%self.param: ref %Optional.313) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc44_33.1: ref %DefaultOptionalStorage.a15 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc44_33.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.a15, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.e71) [concrete = constants.%Destroy.facet.b8a]
// CHECK:STDOUT:   %.loc44_33.2: %Destroy.type = converted constants.%DefaultOptionalStorage.a15, %Destroy.facet.loc44_33.1 [concrete = constants.%Destroy.facet.b8a]
// CHECK:STDOUT:   %Destroy.facet.loc44_33.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.a15, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.e71) [concrete = constants.%Destroy.facet.b8a]
// CHECK:STDOUT:   %.loc44_33.3: %Destroy.type = converted constants.%DefaultOptionalStorage.a15, %Destroy.facet.loc44_33.2 [concrete = constants.%Destroy.facet.b8a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc44_33.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc44(%self.param: ref %Optional.313) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%m.param: ref %DiffMutableRange, %c.param: %DiffConstRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc59: %pattern_type.149 = value_binding_pattern i [concrete = constants.%i.patt.ec6]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %m.ref: ref %DiffMutableRange = name_ref m, %m
// CHECK:STDOUT:   %impl.elem2.loc59: %.759 = impl_witness_access constants.%Iterate.impl_witness.85c, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.d0a]
// CHECK:STDOUT:   %bound_method.loc59_33.1: <bound method> = bound_method %m.ref, %impl.elem2.loc59
// CHECK:STDOUT:   %specific_fn.loc59_33.1: <specific function> = specific_function %impl.elem2.loc59, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.f34) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.169]
// CHECK:STDOUT:   %bound_method.loc59_33.2: <bound method> = bound_method %m.ref, %specific_fn.loc59_33.1
// CHECK:STDOUT:   %var.loc59: ref %tuple.type.ae9 = var_storage invalid
// CHECK:STDOUT:   %.loc59_32.1: %DiffMutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc59: init %tuple.type.ae9 to %var.loc59 = call %bound_method.loc59_33.2(%.loc59_32.1)
// CHECK:STDOUT:   assign %var.loc59, %T.as_type.as.Iterate.impl.NewCursor.call.loc59
// CHECK:STDOUT:   br !for.next.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc59:
// CHECK:STDOUT:   %impl.elem3.loc59: %.212 = impl_witness_access constants.%Iterate.impl_witness.85c, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.484]
// CHECK:STDOUT:   %bound_method.loc59_33.3: <bound method> = bound_method %m.ref, %impl.elem3.loc59
// CHECK:STDOUT:   %specific_fn.loc59_33.2: <specific function> = specific_function %impl.elem3.loc59, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.f34) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.e3f]
// CHECK:STDOUT:   %bound_method.loc59_33.4: <bound method> = bound_method %m.ref, %specific_fn.loc59_33.2
// CHECK:STDOUT:   %.loc59_33.1: ref %Optional.313 = temporary_storage
// CHECK:STDOUT:   %.loc59_32.2: %DiffMutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc59: init %Optional.313 to %.loc59_33.1 = call %bound_method.loc59_33.4(%.loc59_32.2, %var.loc59)
// CHECK:STDOUT:   %.loc59_33.2: ref %Optional.313 = temporary %.loc59_33.1, %T.as_type.as.Iterate.impl.Next.call.loc59
// CHECK:STDOUT:   %.loc59_33.3: %Optional.HasValue.type.834 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.HasValue.6d1]
// CHECK:STDOUT:   %HasValue.ref.loc59: %Optional.HasValue.type.834 = name_ref HasValue, %.loc59_33.3 [concrete = constants.%Optional.HasValue.6d1]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc59: <bound method> = bound_method %.loc59_33.2, %HasValue.ref.loc59
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc59: <specific function> = specific_function %HasValue.ref.loc59, @Optional.HasValue(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.HasValue.specific_fn.edb]
// CHECK:STDOUT:   %bound_method.loc59_33.5: <bound method> = bound_method %.loc59_33.2, %Optional.HasValue.specific_fn.loc59
// CHECK:STDOUT:   %.loc59_33.4: %Optional.313 = acquire_value %.loc59_33.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc59: init bool = call %bound_method.loc59_33.5(%.loc59_33.4)
// CHECK:STDOUT:   %.loc59_33.5: bool = value_of_initializer %Optional.HasValue.call.loc59
// CHECK:STDOUT:   %.loc59_33.6: bool = converted %Optional.HasValue.call.loc59, %.loc59_33.5
// CHECK:STDOUT:   if %.loc59_33.6 br !for.body.loc59 else br !for.done.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc59:
// CHECK:STDOUT:   %.loc59_33.7: %Optional.Get.type.974 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.Get.6dc]
// CHECK:STDOUT:   %Get.ref.loc59: %Optional.Get.type.974 = name_ref Get, %.loc59_33.7 [concrete = constants.%Optional.Get.6dc]
// CHECK:STDOUT:   %Optional.Get.bound.loc59: <bound method> = bound_method %.loc59_33.2, %Get.ref.loc59
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc59: <specific function> = specific_function %Get.ref.loc59, @Optional.Get(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.Get.specific_fn.2d9]
// CHECK:STDOUT:   %bound_method.loc59_33.6: <bound method> = bound_method %.loc59_33.2, %Optional.Get.specific_fn.loc59
// CHECK:STDOUT:   %.loc59_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:   %.loc59_33.9: %Optional.313 = acquire_value %.loc59_33.2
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
// CHECK:STDOUT:   %Destroy.facet.loc59_33.1: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %.loc59_33.12: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc59_33.1 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.2: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %.loc59_33.13: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc59_33.2 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc59_33.2)
// CHECK:STDOUT:   br !for.next.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc59:
// CHECK:STDOUT:   %Destroy.facet.loc59_33.3: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %.loc59_33.14: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc59_33.3 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.4: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %.loc59_33.15: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc59_33.4 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc59_33.2)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc63: %pattern_type.149 = value_binding_pattern i [concrete = constants.%i.patt.ec6]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %DiffConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2.loc63: %.4b3 = impl_witness_access constants.%Iterate.impl_witness.780, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.fb6]
// CHECK:STDOUT:   %bound_method.loc63_33.1: <bound method> = bound_method %c.ref, %impl.elem2.loc63
// CHECK:STDOUT:   %specific_fn.loc63_33.1: <specific function> = specific_function %impl.elem2.loc63, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.5ca) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.c1f]
// CHECK:STDOUT:   %bound_method.loc63_33.2: <bound method> = bound_method %c.ref, %specific_fn.loc63_33.1
// CHECK:STDOUT:   %var.loc63: ref %tuple.type.198 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc63: init %tuple.type.198 to %var.loc63 = call %bound_method.loc63_33.2(%c.ref)
// CHECK:STDOUT:   assign %var.loc63, %T.as_type.as.Iterate.impl.NewCursor.call.loc63
// CHECK:STDOUT:   br !for.next.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc63:
// CHECK:STDOUT:   %impl.elem3.loc63: %.a13 = impl_witness_access constants.%Iterate.impl_witness.780, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.cdc]
// CHECK:STDOUT:   %bound_method.loc63_33.3: <bound method> = bound_method %c.ref, %impl.elem3.loc63
// CHECK:STDOUT:   %specific_fn.loc63_33.2: <specific function> = specific_function %impl.elem3.loc63, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.5ca) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.cde]
// CHECK:STDOUT:   %bound_method.loc63_33.4: <bound method> = bound_method %c.ref, %specific_fn.loc63_33.2
// CHECK:STDOUT:   %.loc63_33.1: ref %Optional.313 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc63: init %Optional.313 to %.loc63_33.1 = call %bound_method.loc63_33.4(%c.ref, %var.loc63)
// CHECK:STDOUT:   %.loc63_33.2: ref %Optional.313 = temporary %.loc63_33.1, %T.as_type.as.Iterate.impl.Next.call.loc63
// CHECK:STDOUT:   %.loc63_33.3: %Optional.HasValue.type.834 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.HasValue.6d1]
// CHECK:STDOUT:   %HasValue.ref.loc63: %Optional.HasValue.type.834 = name_ref HasValue, %.loc63_33.3 [concrete = constants.%Optional.HasValue.6d1]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc63: <bound method> = bound_method %.loc63_33.2, %HasValue.ref.loc63
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc63: <specific function> = specific_function %HasValue.ref.loc63, @Optional.HasValue(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.HasValue.specific_fn.edb]
// CHECK:STDOUT:   %bound_method.loc63_33.5: <bound method> = bound_method %.loc63_33.2, %Optional.HasValue.specific_fn.loc63
// CHECK:STDOUT:   %.loc63_33.4: %Optional.313 = acquire_value %.loc63_33.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc63: init bool = call %bound_method.loc63_33.5(%.loc63_33.4)
// CHECK:STDOUT:   %.loc63_33.5: bool = value_of_initializer %Optional.HasValue.call.loc63
// CHECK:STDOUT:   %.loc63_33.6: bool = converted %Optional.HasValue.call.loc63, %.loc63_33.5
// CHECK:STDOUT:   if %.loc63_33.6 br !for.body.loc63 else br !for.done.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc63:
// CHECK:STDOUT:   %.loc63_33.7: %Optional.Get.type.974 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.Get.6dc]
// CHECK:STDOUT:   %Get.ref.loc63: %Optional.Get.type.974 = name_ref Get, %.loc63_33.7 [concrete = constants.%Optional.Get.6dc]
// CHECK:STDOUT:   %Optional.Get.bound.loc63: <bound method> = bound_method %.loc63_33.2, %Get.ref.loc63
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc63: <specific function> = specific_function %Get.ref.loc63, @Optional.Get(constants.%OptionalStorage.facet.827) [concrete = constants.%Optional.Get.specific_fn.2d9]
// CHECK:STDOUT:   %bound_method.loc63_33.6: <bound method> = bound_method %.loc63_33.2, %Optional.Get.specific_fn.loc63
// CHECK:STDOUT:   %.loc63_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:   %.loc63_33.9: %Optional.313 = acquire_value %.loc63_33.2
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
// CHECK:STDOUT:   %Destroy.facet.loc63_33.1: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %.loc63_33.12: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc63_33.1 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.2: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %.loc63_33.13: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc63_33.2 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc63_33.2)
// CHECK:STDOUT:   br !for.next.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc63:
// CHECK:STDOUT:   %Destroy.facet.loc63_33.3: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %.loc63_33.14: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc63_33.3 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.4: %Destroy.type = facet_value constants.%Optional.313, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   %.loc63_33.15: %Destroy.type = converted constants.%Optional.313, %Destroy.facet.loc63_33.4 [concrete = constants.%Destroy.facet.1e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc63_33.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.6cb
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.842
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.8cf
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.802) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%facet_value.802
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%DiffMutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.611
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.5fe
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.a4b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc40 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.85c
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.f63
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.909
// CHECK:STDOUT:   %.loc44_33.18 => constants.%.759
// CHECK:STDOUT:   %impl.elem2.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.d0a
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.169
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.945
// CHECK:STDOUT:   %as_type => constants.%tuple.type.ae9
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.34d
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.8dd
// CHECK:STDOUT:   %.loc44_33.19 => constants.%.212
// CHECK:STDOUT:   %impl.elem3.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.Next.484
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.e3f
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.09d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.ed8) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%facet_value.ed8
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%DiffConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.7dd
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.9c0
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.992
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc40 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.780
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.d3e
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.57e
// CHECK:STDOUT:   %.loc44_33.18 => constants.%.4b3
// CHECK:STDOUT:   %impl.elem2.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.fb6
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.c1f
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.68b
// CHECK:STDOUT:   %as_type => constants.%tuple.type.198
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.6be
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.0e4
// CHECK:STDOUT:   %.loc44_33.19 => constants.%.a13
// CHECK:STDOUT:   %impl.elem3.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.Next.cdc
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.cde
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.332
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- method_overloads.carbon = $method_overloads
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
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
// CHECK:STDOUT:   %pattern_type.804: type = pattern_type %OverloadValueType [concrete]
// CHECK:STDOUT:   %OverloadValueType.cpp_destructor.type: type = fn_type @OverloadValueType.cpp_destructor [concrete]
// CHECK:STDOUT:   %OverloadValueType.cpp_destructor: %OverloadValueType.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.dd1: <witness> = custom_witness (%OverloadValueType.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.3: type = fn_type @DestroyImpl.WithSelf.Op.loc25_56 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.3: %DestroyImpl.WithSelf.Op.type.dc99b6.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.3: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.3), @DestroyImpl [concrete]
// CHECK:STDOUT:   %OverloadValueType.Op.type: type = fn_type @OverloadValueType.Op [concrete]
// CHECK:STDOUT:   %OverloadValueType.Op: %OverloadValueType.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.619: <witness> = custom_witness (%OverloadValueType.Op), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.f3c: %facet_type.130 = facet_value %OverloadValueType, (%custom_witness.dd1, %custom_witness.07e1bc.3, %custom_witness.619) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.dfa: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.f3c> [concrete]
// CHECK:STDOUT:   %pattern_type.997: type = pattern_type %Iterate_where.type.dfa [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.997 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.dfa = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.3d5: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.patt.9e5: %pattern_type.3d5 = ref_binding_pattern r [symbolic]
// CHECK:STDOUT:   %r.param_patt.874: %pattern_type.3d5 = var_param_pattern %r.patt.9e5 [symbolic]
// CHECK:STDOUT:   %_.patt.a10: %pattern_type.804 = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.6c1: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.16f: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.6c1) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.8c4: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.16f) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.ee3: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.16f) [symbolic]
// CHECK:STDOUT:   %.a7e: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.8c4, %Iterate.facet.16f [symbolic]
// CHECK:STDOUT:   %impl.elem2.724: %.a7e = impl_witness_access %Iterate.lookup_impl_witness.6c1, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.ebf: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.6c1, element1 [symbolic]
// CHECK:STDOUT:   %as_type.a4f: type = facet_access_type %impl.elem1.ebf [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.10c: <specific function> = specific_impl_function %impl.elem2.724, @Iterate.WithSelf.NewCursor(%Iterate.facet.16f) [symbolic]
// CHECK:STDOUT:   %.054: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.ee3, %Iterate.facet.16f [symbolic]
// CHECK:STDOUT:   %impl.elem3.b65: %.054 = impl_witness_access %Iterate.lookup_impl_witness.6c1, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.2d1: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.f3c) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.80d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.f3c) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.6: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.6: %SubobjectDestroy.WithSelf.Op.type.2cb159.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.979: %Destroy.type = facet_value %DefaultOptionalStorage.2d1, (%custom_witness.d60edf.6, %DestroyImpl.impl_witness.80d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.398: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.f3c) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.7e4: %OptionalStorage.type = facet_value %OverloadValueType, (%OptionalStorage.impl_witness.398) [concrete]
// CHECK:STDOUT:   %Optional.18a: type = class_type @Optional, @Optional(%OptionalStorage.facet.7e4) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.c4d: <specific function> = specific_impl_function %impl.elem3.b65, @Iterate.WithSelf.Next(%Iterate.facet.16f) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.310: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.7e4) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.13a: %Optional.HasValue.type.310 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.c73: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.7e4) [concrete]
// CHECK:STDOUT:   %Optional.Get.d48: %Optional.Get.type.c73 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.9b2: <specific function> = specific_function %Optional.HasValue.13a, @Optional.HasValue(%OptionalStorage.facet.7e4) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.254: <specific function> = specific_function %Optional.Get.d48, @Optional.Get(%OptionalStorage.facet.7e4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc27 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.7: type = fn_type @DestroyImpl.WithSelf.Op.loc27 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.7: %DestroyImpl.WithSelf.Op.type.dc99b6.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.7: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.7), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.bdc: %Destroy.type = facet_value %Optional.18a, (%custom_witness.d60edf.7, %custom_witness.07e1bc.7) [concrete]
// CHECK:STDOUT:   %Range: type = class_type @Range [concrete]
// CHECK:STDOUT:   %pattern_type.23f: type = pattern_type %Range [concrete]
// CHECK:STDOUT:   %.26519c.2: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.2: <witness> = complete_type_witness %.26519c.2 [concrete]
// CHECK:STDOUT:   %Iterator: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Range.Begin.type: type = fn_type @Range.Begin [concrete]
// CHECK:STDOUT:   %Range.Begin: %Range.Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %Range.End.type: type = fn_type @Range.End [concrete]
// CHECK:STDOUT:   %Range.End: %Range.End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.afd: <witness> = custom_witness (%Iterator, %Iterator, %Range.Begin, %Range.End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.type: type = fn_type @Iterator.cpp_destructor [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor: %Iterator.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ecc: <witness> = custom_witness (%Iterator.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.8: type = fn_type @DestroyImpl.WithSelf.Op.loc32 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.8: %DestroyImpl.WithSelf.Op.type.dc99b6.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.8: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.8), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.738c6f.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.a77356.1: %Iterator.Op.type.738c6f.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.708: <witness> = custom_witness (%OverloadValueType, %Iterator.Op.a77356.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.738c6f.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.a77356.2: %Iterator.Op.type.738c6f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fd1: <witness> = custom_witness (%Iterator.Op.a77356.2), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a1e: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Iterator) [concrete]
// CHECK:STDOUT:   %facet_value.770: %CppRange_where.type.4d3 = facet_value %Range, (%custom_witness.ecc, %custom_witness.07e1bc.8, %custom_witness.dd1, %custom_witness.07e1bc.3, %custom_witness.619, %custom_witness.ecc, %custom_witness.07e1bc.8, %custom_witness.708, %custom_witness.fd1, %custom_witness.a1e, %custom_witness.afd) [concrete]
// CHECK:STDOUT:   %tuple.type.e95: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.9: type = fn_type @DestroyImpl.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.9: %DestroyImpl.WithSelf.Op.type.dc99b6.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.9: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.9), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.b3a: %Destroy.type = facet_value %tuple.type.e95, (%custom_witness.d60edf.8, %custom_witness.07e1bc.9) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.1ad: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.770) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.2fd: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.770) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.420: %T.as_type.as.Iterate.impl.NewCursor.type.2fd = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.6be: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.770) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.093: %T.as_type.as.Iterate.impl.Next.type.6be = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.cfe: %Iterate_where.type.dfa = facet_value %Range, (%Iterate.impl_witness.1ad) [concrete]
// CHECK:STDOUT:   %r.patt.b9f: %pattern_type.23f = ref_binding_pattern r [concrete]
// CHECK:STDOUT:   %r.param_patt.466: %pattern_type.23f = var_param_pattern %r.patt.b9f [concrete]
// CHECK:STDOUT:   %Iterate.facet.4b8: %Iterate.type = facet_value %Range, (%Iterate.impl_witness.1ad) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.fb3: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.4b8) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.dcb: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.4b8) [concrete]
// CHECK:STDOUT:   %.ff3: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.fb3, %Iterate.facet.4b8 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.420, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.770) [concrete]
// CHECK:STDOUT:   %.c79: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.dcb, %Iterate.facet.4b8 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.093, @T.as_type.as.Iterate.impl.Next(%facet_value.770) [concrete]
// CHECK:STDOUT:   %complete_type.b2f: <witness> = complete_type_witness %tuple.type.e95 [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.f1a: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.b3a) [concrete]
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
// CHECK:STDOUT: generic fn @TestIterate(%R.loc25_17.2: %Iterate_where.type.dfa) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc25_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.6c1)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc25_83.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.16f)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.8c4)]
// CHECK:STDOUT:   %.loc27_37.18: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc27_37.18 (constants.%.a7e)]
// CHECK:STDOUT:   %impl.elem2.loc27_37.2: @TestIterate.%.loc27_37.18 (%.a7e) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc27_37.2 (constants.%impl.elem2.724)]
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.3: <specific function> = specific_impl_function %impl.elem2.loc27_37.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc27_37.3 (constants.%specific_impl_fn.10c)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.ee3)]
// CHECK:STDOUT:   %.loc27_37.19: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc27_37.19 (constants.%.054)]
// CHECK:STDOUT:   %impl.elem3.loc27_37.2: @TestIterate.%.loc27_37.19 (%.054) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc27_37.2 (constants.%impl.elem3.b65)]
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.4: <specific function> = specific_impl_function %impl.elem3.loc27_37.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc27_37.4 (constants.%specific_impl_fn.c4d)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: ref @TestIterate.%R.as_type.loc25_83.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %_.patt: %pattern_type.804 = value_binding_pattern _ [concrete = constants.%_.patt.a10]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: ref @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc27_37.1: @TestIterate.%.loc27_37.18 (%.a7e) = impl_witness_access constants.%Iterate.lookup_impl_witness.6c1, element2 [symbolic = %impl.elem2.loc27_37.2 (constants.%impl.elem2.724)]
// CHECK:STDOUT:     %bound_method.loc27_37.1: <bound method> = bound_method %r.ref, %impl.elem2.loc27_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc27_37.1: <specific function> = specific_impl_function %impl.elem2.loc27_37.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.16f) [symbolic = %specific_impl_fn.loc27_37.3 (constants.%specific_impl_fn.10c)]
// CHECK:STDOUT:     %bound_method.loc27_37.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc27_37.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.a4f) = var_storage invalid
// CHECK:STDOUT:     %.loc27_36.1: @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.a4f) to %var = call %bound_method.loc27_37.2(%.loc27_36.1)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc27_37.1: @TestIterate.%.loc27_37.19 (%.054) = impl_witness_access constants.%Iterate.lookup_impl_witness.6c1, element3 [symbolic = %impl.elem3.loc27_37.2 (constants.%impl.elem3.b65)]
// CHECK:STDOUT:     %bound_method.loc27_37.3: <bound method> = bound_method %r.ref, %impl.elem3.loc27_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc27_37.2: <specific function> = specific_impl_function %impl.elem3.loc27_37.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.16f) [symbolic = %specific_impl_fn.loc27_37.4 (constants.%specific_impl_fn.c4d)]
// CHECK:STDOUT:     %bound_method.loc27_37.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc27_37.2
// CHECK:STDOUT:     %.loc27_37.1: ref %Optional.18a = temporary_storage
// CHECK:STDOUT:     %.loc27_36.2: @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.18a to %.loc27_37.1 = call %bound_method.loc27_37.4(%.loc27_36.2, %var)
// CHECK:STDOUT:     %.loc27_37.2: ref %Optional.18a = temporary %.loc27_37.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc27_37.3: %Optional.HasValue.type.310 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.7e4) [concrete = constants.%Optional.HasValue.13a]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.310 = name_ref HasValue, %.loc27_37.3 [concrete = constants.%Optional.HasValue.13a]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc27_37.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.7e4) [concrete = constants.%Optional.HasValue.specific_fn.9b2]
// CHECK:STDOUT:     %bound_method.loc27_37.5: <bound method> = bound_method %.loc27_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc27_37.4: %Optional.18a = acquire_value %.loc27_37.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc27_37.5(%.loc27_37.4)
// CHECK:STDOUT:     %.loc27_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc27_37.6: bool = converted %Optional.HasValue.call, %.loc27_37.5
// CHECK:STDOUT:     if %.loc27_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc27_37.7: %Optional.Get.type.c73 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.7e4) [concrete = constants.%Optional.Get.d48]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.c73 = name_ref Get, %.loc27_37.7 [concrete = constants.%Optional.Get.d48]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc27_37.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.7e4) [concrete = constants.%Optional.Get.specific_fn.254]
// CHECK:STDOUT:     %bound_method.loc27_37.6: <bound method> = bound_method %.loc27_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc27_37.8: ref %OverloadValueType = temporary_storage
// CHECK:STDOUT:     %.loc27_37.9: %Optional.18a = acquire_value %.loc27_37.2
// CHECK:STDOUT:     %Optional.Get.call: init %OverloadValueType to %.loc27_37.8 = call %bound_method.loc27_37.6(%.loc27_37.9)
// CHECK:STDOUT:     %.loc27_37.10: ref %OverloadValueType = temporary %.loc27_37.8, %Optional.Get.call
// CHECK:STDOUT:     %.loc27_37.11: %OverloadValueType = acquire_value %.loc27_37.10
// CHECK:STDOUT:     %.loc27_14: type = splice_block %OverloadValueType.ref.loc27 [concrete = constants.%OverloadValueType] {
// CHECK:STDOUT:       %Cpp.ref.loc27: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %OverloadValueType.ref.loc27: type = name_ref OverloadValueType, imports.%OverloadValueType.decl [concrete = constants.%OverloadValueType]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %_: %OverloadValueType = wrapper_binding _, %.loc27_37.11
// CHECK:STDOUT:     %Destroy.facet.loc27_37.1: %Destroy.type = facet_value constants.%Optional.18a, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:     %.loc27_37.12: %Destroy.type = converted constants.%Optional.18a, %Destroy.facet.loc27_37.1 [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.2: %Destroy.type = facet_value constants.%Optional.18a, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:     %.loc27_37.13: %Destroy.type = converted constants.%Optional.18a, %Destroy.facet.loc27_37.2 [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc27_37.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc27_37.3: %Destroy.type = facet_value constants.%Optional.18a, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:     %.loc27_37.14: %Destroy.type = converted constants.%Optional.18a, %Destroy.facet.loc27_37.3 [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.4: %Destroy.type = facet_value constants.%Optional.18a, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:     %.loc27_37.15: %Destroy.type = converted constants.%Optional.18a, %Destroy.facet.loc27_37.4 [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc27_37.2)
// CHECK:STDOUT:     %.loc27_37.16: %Destroy.type = converted constants.%as_type.a4f, constants.%impl.elem1.ebf [symbolic = %impl.elem1 (constants.%impl.elem1.ebf)]
// CHECK:STDOUT:     %.loc27_37.17: %Destroy.type = converted constants.%as_type.a4f, constants.%impl.elem1.ebf [symbolic = %impl.elem1 (constants.%impl.elem1.ebf)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27(%self.param: ref %Optional.18a) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc27_37.1: ref %DefaultOptionalStorage.2d1 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc27_37.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.2d1, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.80d) [concrete = constants.%Destroy.facet.979]
// CHECK:STDOUT:   %.loc27_37.2: %Destroy.type = converted constants.%DefaultOptionalStorage.2d1, %Destroy.facet.loc27_37.1 [concrete = constants.%Destroy.facet.979]
// CHECK:STDOUT:   %Destroy.facet.loc27_37.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.2d1, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.80d) [concrete = constants.%Destroy.facet.979]
// CHECK:STDOUT:   %.loc27_37.3: %Destroy.type = converted constants.%DefaultOptionalStorage.2d1, %Destroy.facet.loc27_37.2 [concrete = constants.%Destroy.facet.979]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc27_37.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc27(%self.param: ref %Optional.18a) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%r.param: ref %Range) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt: %pattern_type.804 = value_binding_pattern _ [concrete = constants.%_.patt.a10]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %r.ref: ref %Range = name_ref r, %r
// CHECK:STDOUT:   %impl.elem2: %.ff3 = impl_witness_access constants.%Iterate.impl_witness.1ad, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.420]
// CHECK:STDOUT:   %bound_method.loc37_37.1: <bound method> = bound_method %r.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc37_37.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.770) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc37_37.2: <bound method> = bound_method %r.ref, %specific_fn.loc37_37.1
// CHECK:STDOUT:   %var: ref %tuple.type.e95 = var_storage invalid
// CHECK:STDOUT:   %.loc37_36.1: %Range = acquire_value %r.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.e95 to %var = call %bound_method.loc37_37.2(%.loc37_36.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.c79 = impl_witness_access constants.%Iterate.impl_witness.1ad, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.093]
// CHECK:STDOUT:   %bound_method.loc37_37.3: <bound method> = bound_method %r.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc37_37.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.770) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc37_37.4: <bound method> = bound_method %r.ref, %specific_fn.loc37_37.2
// CHECK:STDOUT:   %.loc37_37.1: ref %Optional.18a = temporary_storage
// CHECK:STDOUT:   %.loc37_36.2: %Range = acquire_value %r.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.18a to %.loc37_37.1 = call %bound_method.loc37_37.4(%.loc37_36.2, %var)
// CHECK:STDOUT:   %.loc37_37.2: ref %Optional.18a = temporary %.loc37_37.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc37_37.3: %Optional.HasValue.type.310 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.7e4) [concrete = constants.%Optional.HasValue.13a]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.310 = name_ref HasValue, %.loc37_37.3 [concrete = constants.%Optional.HasValue.13a]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc37_37.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.7e4) [concrete = constants.%Optional.HasValue.specific_fn.9b2]
// CHECK:STDOUT:   %bound_method.loc37_37.5: <bound method> = bound_method %.loc37_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc37_37.4: %Optional.18a = acquire_value %.loc37_37.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc37_37.5(%.loc37_37.4)
// CHECK:STDOUT:   %.loc37_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc37_37.6: bool = converted %Optional.HasValue.call, %.loc37_37.5
// CHECK:STDOUT:   if %.loc37_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc37_37.7: %Optional.Get.type.c73 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.7e4) [concrete = constants.%Optional.Get.d48]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.c73 = name_ref Get, %.loc37_37.7 [concrete = constants.%Optional.Get.d48]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc37_37.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.7e4) [concrete = constants.%Optional.Get.specific_fn.254]
// CHECK:STDOUT:   %bound_method.loc37_37.6: <bound method> = bound_method %.loc37_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc37_37.8: ref %OverloadValueType = temporary_storage
// CHECK:STDOUT:   %.loc37_37.9: %Optional.18a = acquire_value %.loc37_37.2
// CHECK:STDOUT:   %Optional.Get.call: init %OverloadValueType to %.loc37_37.8 = call %bound_method.loc37_37.6(%.loc37_37.9)
// CHECK:STDOUT:   %.loc37_37.10: ref %OverloadValueType = temporary %.loc37_37.8, %Optional.Get.call
// CHECK:STDOUT:   %.loc37_37.11: %OverloadValueType = acquire_value %.loc37_37.10
// CHECK:STDOUT:   %.loc37_14: type = splice_block %OverloadValueType.ref [concrete = constants.%OverloadValueType] {
// CHECK:STDOUT:     %Cpp.ref.loc37: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %OverloadValueType.ref: type = name_ref OverloadValueType, imports.%OverloadValueType.decl [concrete = constants.%OverloadValueType]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_: %OverloadValueType = wrapper_binding _, %.loc37_37.11
// CHECK:STDOUT:   %Destroy.facet.loc37_37.1: %Destroy.type = facet_value constants.%Optional.18a, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:   %.loc37_37.12: %Destroy.type = converted constants.%Optional.18a, %Destroy.facet.loc37_37.1 [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.2: %Destroy.type = facet_value constants.%Optional.18a, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:   %.loc37_37.13: %Destroy.type = converted constants.%Optional.18a, %Destroy.facet.loc37_37.2 [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc37_37.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc37_37.3: %Destroy.type = facet_value constants.%Optional.18a, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:   %.loc37_37.14: %Destroy.type = converted constants.%Optional.18a, %Destroy.facet.loc37_37.3 [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.4: %Destroy.type = facet_value constants.%Optional.18a, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:   %.loc37_37.15: %Destroy.type = converted constants.%Optional.18a, %Destroy.facet.loc37_37.4 [concrete = constants.%Destroy.facet.bdc]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc37_37.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc25_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc25_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc25_83.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.3d5
// CHECK:STDOUT:   %r.patt.loc25_81.2 => constants.%r.patt.9e5
// CHECK:STDOUT:   %r.param_patt.loc25_76.2 => constants.%r.param_patt.874
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.cfe) {
// CHECK:STDOUT:   %R.patt.loc25_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc25_17.1 => constants.%facet_value.cfe
// CHECK:STDOUT:   %R.as_type.loc25_83.1 => constants.%Range
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.23f
// CHECK:STDOUT:   %r.patt.loc25_81.2 => constants.%r.patt.b9f
// CHECK:STDOUT:   %r.param_patt.loc25_76.2 => constants.%r.param_patt.466
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc25 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.1ad
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.4b8
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.fb3
// CHECK:STDOUT:   %.loc27_37.18 => constants.%.ff3
// CHECK:STDOUT:   %impl.elem2.loc27_37.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.420
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.b3a
// CHECK:STDOUT:   %as_type => constants.%tuple.type.e95
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.b2f
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.dcb
// CHECK:STDOUT:   %.loc27_37.19 => constants.%.c79
// CHECK:STDOUT:   %impl.elem3.loc27_37.2 => constants.%T.as_type.as.Iterate.impl.Next.093
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.f1a
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- adl_return_same_types.carbon = $adl_return_same_types
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.5cd8: <witness> = lookup_impl_witness %impl.elem0.8fd, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f40: <witness> = lookup_impl_witness %impl.elem0.8fd, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.467: <witness> = lookup_impl_witness %impl.elem0.8fd, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.692: %facet_type.130 = facet_value %impl.elem0.8fd, (%SubobjectDestroy.lookup_impl_witness.5cd8, %DestroyImpl.lookup_impl_witness.f40, %Copy.lookup_impl_witness.467) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %f64.761: type = class_type @Float, @Float(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.667: type = pattern_type %f64.761 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc20_53.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.4: type = fn_type @DestroyImpl.WithSelf.Op.loc20_53.2 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.4: %DestroyImpl.WithSelf.Op.type.dc99b6.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.4: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.4), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.type.750: type = fn_type @Float.as.Copy.impl.Op, @Float.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.037: %Float.as.Copy.impl.Op.type.750 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.d03: <witness> = impl_witness imports.%Copy.impl_witness_table.1dd, @Float.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.bed: %facet_type.130 = facet_value %f64.761, (%custom_witness.d60edf.4, %custom_witness.07e1bc.4, %Copy.impl_witness.d03) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.7ce: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.bed> [concrete]
// CHECK:STDOUT:   %pattern_type.db0: type = pattern_type %Iterate_where.type.7ce [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.db0 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.7ce = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.de8: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.9e1: %pattern_type.de8 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.2b5: %pattern_type.de8 = wrapper_binding_pattern r, %r.param_patt.9e1 [symbolic]
// CHECK:STDOUT:   %i.patt.f52: %pattern_type.667 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.030: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.9e4: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.030) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.1ec: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.9e4) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.f6b: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.9e4) [symbolic]
// CHECK:STDOUT:   %.8fa: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.1ec, %Iterate.facet.9e4 [symbolic]
// CHECK:STDOUT:   %impl.elem2.cbb: %.8fa = impl_witness_access %Iterate.lookup_impl_witness.030, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.7af: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.030, element1 [symbolic]
// CHECK:STDOUT:   %as_type.30f: type = facet_access_type %impl.elem1.7af [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.13d: <specific function> = specific_impl_function %impl.elem2.cbb, @Iterate.WithSelf.NewCursor(%Iterate.facet.9e4) [symbolic]
// CHECK:STDOUT:   %.3c6: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.f6b, %Iterate.facet.9e4 [symbolic]
// CHECK:STDOUT:   %impl.elem3.12b: %.3c6 = impl_witness_access %Iterate.lookup_impl_witness.030, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.ba7: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.bed) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.025: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.bed) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.d60: %Destroy.type = facet_value %DefaultOptionalStorage.ba7, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.025) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.e35: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.bed) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.202: %OptionalStorage.type = facet_value %f64.761, (%OptionalStorage.impl_witness.e35) [concrete]
// CHECK:STDOUT:   %Optional.7ea: type = class_type @Optional, @Optional(%OptionalStorage.facet.202) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.c02: <specific function> = specific_impl_function %impl.elem3.12b, @Iterate.WithSelf.Next(%Iterate.facet.9e4) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.171: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.202) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.ccf: %Optional.HasValue.type.171 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.ddd: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.202) [concrete]
// CHECK:STDOUT:   %Optional.Get.091: %Optional.Get.type.ddd = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.315: <specific function> = specific_function %Optional.HasValue.ccf, @Optional.HasValue(%OptionalStorage.facet.202) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.a80: <specific function> = specific_function %Optional.Get.091, @Optional.Get(%OptionalStorage.facet.202) [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.8: type = fn_type @DestroyImpl.WithSelf.Op.loc24 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.8: %DestroyImpl.WithSelf.Op.type.dc99b6.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.8: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.8), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.538: %Destroy.type = facet_value %Optional.7ea, (%custom_witness.d60edf.9, %custom_witness.07e1bc.8) [concrete]
// CHECK:STDOUT:   %ConstRange: type = class_type @ConstRange [concrete]
// CHECK:STDOUT:   %pattern_type.025: type = pattern_type %ConstRange [concrete]
// CHECK:STDOUT:   %.26519c.1: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.1: <witness> = complete_type_witness %.26519c.1 [concrete]
// CHECK:STDOUT:   %Iterator: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Begin.type: type = fn_type @Begin [concrete]
// CHECK:STDOUT:   %Begin: %Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %End.type: type = fn_type @End [concrete]
// CHECK:STDOUT:   %End: %End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.15b: <witness> = custom_witness (%Iterator, %Iterator, %Begin, %End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.type: type = fn_type @Iterator.cpp_destructor [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor: %Iterator.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.eb7: <witness> = custom_witness (%Iterator.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.9: type = fn_type @DestroyImpl.WithSelf.Op.loc31 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.9: %DestroyImpl.WithSelf.Op.type.dc99b6.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.9: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.9), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.f1d487.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.92a776.1: %Iterator.Op.type.f1d487.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ed3: <witness> = custom_witness (%f64.761, %Iterator.Op.92a776.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.f1d487.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.92a776.2: %Iterator.Op.type.f1d487.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3a7: <witness> = custom_witness (%Iterator.Op.92a776.2), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.499: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Iterator) [concrete]
// CHECK:STDOUT:   %facet_value.566: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.eb7, %custom_witness.07e1bc.9, %custom_witness.d60edf.4, %custom_witness.07e1bc.4, %Copy.impl_witness.d03, %custom_witness.eb7, %custom_witness.07e1bc.9, %custom_witness.ed3, %custom_witness.3a7, %custom_witness.499, %custom_witness.15b) [concrete]
// CHECK:STDOUT:   %tuple.type.cb0: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.10: type = fn_type @DestroyImpl.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.10: %DestroyImpl.WithSelf.Op.type.dc99b6.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.10: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.10), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.85a: %Destroy.type = facet_value %tuple.type.cb0, (%custom_witness.d60edf.10, %custom_witness.07e1bc.10) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.26d: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.566) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.af0: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.566) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.c1f: %T.as_type.as.Iterate.impl.NewCursor.type.af0 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.891: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.566) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.1a5: %T.as_type.as.Iterate.impl.Next.type.891 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.b55: %Iterate_where.type.7ce = facet_value %ConstRange, (%Iterate.impl_witness.26d) [concrete]
// CHECK:STDOUT:   %r.param_patt.a73: %pattern_type.025 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.0b5: %pattern_type.025 = wrapper_binding_pattern r, %r.param_patt.a73 [concrete]
// CHECK:STDOUT:   %Iterate.facet.b16: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.26d) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.577: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.b16) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.b6c: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.b16) [concrete]
// CHECK:STDOUT:   %.0661: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.577, %Iterate.facet.b16 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.c1f, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.566) [concrete]
// CHECK:STDOUT:   %.aad: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.b6c, %Iterate.facet.b16 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.1a5, @T.as_type.as.Iterate.impl.Next(%facet_value.566) [concrete]
// CHECK:STDOUT:   %complete_type.e83: <witness> = complete_type_witness %tuple.type.cb0 [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6bf: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.85a) [concrete]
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
// CHECK:STDOUT: generic fn @TestIterate(%R.loc20_17.2: %Iterate_where.type.7ce) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc20_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.030)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc20_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.9e4)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.1ec)]
// CHECK:STDOUT:   %.loc24_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc24_19.17 (constants.%.8fa)]
// CHECK:STDOUT:   %impl.elem2.loc24_19.2: @TestIterate.%.loc24_19.17 (%.8fa) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc24_19.2 (constants.%impl.elem2.cbb)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.3: <specific function> = specific_impl_function %impl.elem2.loc24_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc24_19.3 (constants.%specific_impl_fn.13d)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.f6b)]
// CHECK:STDOUT:   %.loc24_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc24_19.18 (constants.%.3c6)]
// CHECK:STDOUT:   %impl.elem3.loc24_19.2: @TestIterate.%.loc24_19.18 (%.3c6) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc24_19.2 (constants.%impl.elem3.12b)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.4: <specific function> = specific_impl_function %impl.elem3.loc24_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc24_19.4 (constants.%specific_impl_fn.c02)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc20_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc20_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc24_19.1: @TestIterate.%.loc24_19.17 (%.8fa) = impl_witness_access constants.%Iterate.lookup_impl_witness.030, element2 [symbolic = %impl.elem2.loc24_19.2 (constants.%impl.elem2.cbb)]
// CHECK:STDOUT:     %bound_method.loc24_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc24_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_19.1: <specific function> = specific_impl_function %impl.elem2.loc24_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.9e4) [symbolic = %specific_impl_fn.loc24_19.3 (constants.%specific_impl_fn.13d)]
// CHECK:STDOUT:     %bound_method.loc24_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc24_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.30f) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.30f) to %var = call %bound_method.loc24_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc24_19.1: @TestIterate.%.loc24_19.18 (%.3c6) = impl_witness_access constants.%Iterate.lookup_impl_witness.030, element3 [symbolic = %impl.elem3.loc24_19.2 (constants.%impl.elem3.12b)]
// CHECK:STDOUT:     %bound_method.loc24_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc24_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_19.2: <specific function> = specific_impl_function %impl.elem3.loc24_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.9e4) [symbolic = %specific_impl_fn.loc24_19.4 (constants.%specific_impl_fn.c02)]
// CHECK:STDOUT:     %bound_method.loc24_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc24_19.2
// CHECK:STDOUT:     %.loc24_19.1: ref %Optional.7ea = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.7ea to %.loc24_19.1 = call %bound_method.loc24_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc24_19.2: ref %Optional.7ea = temporary %.loc24_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc24_19.3: %Optional.HasValue.type.171 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.HasValue.ccf]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.171 = name_ref HasValue, %.loc24_19.3 [concrete = constants.%Optional.HasValue.ccf]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc24_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.HasValue.specific_fn.315]
// CHECK:STDOUT:     %bound_method.loc24_19.5: <bound method> = bound_method %.loc24_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc24_19.4: %Optional.7ea = acquire_value %.loc24_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc24_19.5(%.loc24_19.4)
// CHECK:STDOUT:     %.loc24_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc24_19.6: bool = converted %Optional.HasValue.call, %.loc24_19.5
// CHECK:STDOUT:     if %.loc24_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc24_19.7: %Optional.Get.type.ddd = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.Get.091]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.ddd = name_ref Get, %.loc24_19.7 [concrete = constants.%Optional.Get.091]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc24_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.Get.specific_fn.a80]
// CHECK:STDOUT:     %bound_method.loc24_19.6: <bound method> = bound_method %.loc24_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc24_19.8: %Optional.7ea = acquire_value %.loc24_19.2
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
// CHECK:STDOUT:     %Destroy.facet.loc24_19.1: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %.loc24_19.11: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc24_19.1 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %Destroy.facet.loc24_19.2: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %.loc24_19.12: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc24_19.2 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc24_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc24_19.3: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %.loc24_19.13: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc24_19.3 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %Destroy.facet.loc24_19.4: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %.loc24_19.14: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc24_19.4 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc24_19.2)
// CHECK:STDOUT:     %.loc24_19.15: %Destroy.type = converted constants.%as_type.30f, constants.%impl.elem1.7af [symbolic = %impl.elem1 (constants.%impl.elem1.7af)]
// CHECK:STDOUT:     %.loc24_19.16: %Destroy.type = converted constants.%as_type.30f, constants.%impl.elem1.7af [symbolic = %impl.elem1 (constants.%impl.elem1.7af)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24(%self.param: ref %Optional.7ea) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc24_19.1: ref %DefaultOptionalStorage.ba7 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc24_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.ba7, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.025) [concrete = constants.%Destroy.facet.d60]
// CHECK:STDOUT:   %.loc24_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.ba7, %Destroy.facet.loc24_19.1 [concrete = constants.%Destroy.facet.d60]
// CHECK:STDOUT:   %Destroy.facet.loc24_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.ba7, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.025) [concrete = constants.%Destroy.facet.d60]
// CHECK:STDOUT:   %.loc24_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.ba7, %Destroy.facet.loc24_19.2 [concrete = constants.%Destroy.facet.d60]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc24_19.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc24(%self.param: ref %Optional.7ea) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%c.param: %ConstRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %ConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2: %.0661 = impl_witness_access constants.%Iterate.impl_witness.26d, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.c1f]
// CHECK:STDOUT:   %bound_method.loc38_19.1: <bound method> = bound_method %c.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc38_19.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.566) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc38_19.2: <bound method> = bound_method %c.ref, %specific_fn.loc38_19.1
// CHECK:STDOUT:   %var: ref %tuple.type.cb0 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.cb0 to %var = call %bound_method.loc38_19.2(%c.ref)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.aad = impl_witness_access constants.%Iterate.impl_witness.26d, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.1a5]
// CHECK:STDOUT:   %bound_method.loc38_19.3: <bound method> = bound_method %c.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc38_19.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.566) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc38_19.4: <bound method> = bound_method %c.ref, %specific_fn.loc38_19.2
// CHECK:STDOUT:   %.loc38_19.1: ref %Optional.7ea = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.7ea to %.loc38_19.1 = call %bound_method.loc38_19.4(%c.ref, %var)
// CHECK:STDOUT:   %.loc38_19.2: ref %Optional.7ea = temporary %.loc38_19.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc38_19.3: %Optional.HasValue.type.171 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.HasValue.ccf]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.171 = name_ref HasValue, %.loc38_19.3 [concrete = constants.%Optional.HasValue.ccf]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc38_19.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.HasValue.specific_fn.315]
// CHECK:STDOUT:   %bound_method.loc38_19.5: <bound method> = bound_method %.loc38_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc38_19.4: %Optional.7ea = acquire_value %.loc38_19.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc38_19.5(%.loc38_19.4)
// CHECK:STDOUT:   %.loc38_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc38_19.6: bool = converted %Optional.HasValue.call, %.loc38_19.5
// CHECK:STDOUT:   if %.loc38_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc38_19.7: %Optional.Get.type.ddd = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.Get.091]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.ddd = name_ref Get, %.loc38_19.7 [concrete = constants.%Optional.Get.091]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc38_19.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.Get.specific_fn.a80]
// CHECK:STDOUT:   %bound_method.loc38_19.6: <bound method> = bound_method %.loc38_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc38_19.8: %Optional.7ea = acquire_value %.loc38_19.2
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
// CHECK:STDOUT:   %Destroy.facet.loc38_19.1: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %.loc38_19.11: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc38_19.1 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.2: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %.loc38_19.12: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc38_19.2 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc38_19.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc38_19.3: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %.loc38_19.13: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc38_19.3 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.4: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %.loc38_19.14: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc38_19.4 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc38_19.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc20_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc20_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc20_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.de8
// CHECK:STDOUT:   %r.param_patt.loc20_59.2 => constants.%r.param_patt.9e1
// CHECK:STDOUT:   %r.patt.loc20_59.2 => constants.%r.patt.2b5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.b55) {
// CHECK:STDOUT:   %R.patt.loc20_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc20_17.1 => constants.%facet_value.b55
// CHECK:STDOUT:   %R.as_type.loc20_61.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.025
// CHECK:STDOUT:   %r.param_patt.loc20_59.2 => constants.%r.param_patt.a73
// CHECK:STDOUT:   %r.patt.loc20_59.2 => constants.%r.patt.0b5
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc20 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.26d
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.b16
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.577
// CHECK:STDOUT:   %.loc24_19.17 => constants.%.0661
// CHECK:STDOUT:   %impl.elem2.loc24_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.c1f
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.85a
// CHECK:STDOUT:   %as_type => constants.%tuple.type.cb0
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.e83
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.b6c
// CHECK:STDOUT:   %.loc24_19.18 => constants.%.aad
// CHECK:STDOUT:   %impl.elem3.loc24_19.2 => constants.%T.as_type.as.Iterate.impl.Next.1a5
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.6bf
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_todo_adl_returns_same_types_mutable.carbon = $fail_todo_adl_returns_same_types_mutable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.5cd8: <witness> = lookup_impl_witness %impl.elem0.8fd, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f40: <witness> = lookup_impl_witness %impl.elem0.8fd, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.467: <witness> = lookup_impl_witness %impl.elem0.8fd, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.692: %facet_type.130 = facet_value %impl.elem0.8fd, (%SubobjectDestroy.lookup_impl_witness.5cd8, %DestroyImpl.lookup_impl_witness.f40, %Copy.lookup_impl_witness.467) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %f64.761: type = class_type @Float, @Float(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.667: type = pattern_type %f64.761 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc64_53.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.4: type = fn_type @DestroyImpl.WithSelf.Op.loc64_53.2 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.4: %DestroyImpl.WithSelf.Op.type.dc99b6.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.4: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.4), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.type.750: type = fn_type @Float.as.Copy.impl.Op, @Float.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.037: %Float.as.Copy.impl.Op.type.750 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.d03: <witness> = impl_witness imports.%Copy.impl_witness_table.1dd, @Float.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.bed: %facet_type.130 = facet_value %f64.761, (%custom_witness.d60edf.4, %custom_witness.07e1bc.4, %Copy.impl_witness.d03) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.7ce: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.bed> [concrete]
// CHECK:STDOUT:   %pattern_type.db0: type = pattern_type %Iterate_where.type.7ce [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.db0 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.7ce = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.de8: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.9e1: %pattern_type.de8 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.2b5: %pattern_type.de8 = wrapper_binding_pattern r, %r.param_patt.9e1 [symbolic]
// CHECK:STDOUT:   %i.patt.f52: %pattern_type.667 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.030: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.9e4: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.030) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.1ec: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.9e4) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.f6b: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.9e4) [symbolic]
// CHECK:STDOUT:   %.8fa: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.1ec, %Iterate.facet.9e4 [symbolic]
// CHECK:STDOUT:   %impl.elem2.cbb: %.8fa = impl_witness_access %Iterate.lookup_impl_witness.030, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.7af: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.030, element1 [symbolic]
// CHECK:STDOUT:   %as_type.30f: type = facet_access_type %impl.elem1.7af [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.13d: <specific function> = specific_impl_function %impl.elem2.cbb, @Iterate.WithSelf.NewCursor(%Iterate.facet.9e4) [symbolic]
// CHECK:STDOUT:   %.3c6: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.f6b, %Iterate.facet.9e4 [symbolic]
// CHECK:STDOUT:   %impl.elem3.12b: %.3c6 = impl_witness_access %Iterate.lookup_impl_witness.030, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.ba7: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.bed) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.025: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.bed) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.d60: %Destroy.type = facet_value %DefaultOptionalStorage.ba7, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.025) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.e35: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.bed) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.202: %OptionalStorage.type = facet_value %f64.761, (%OptionalStorage.impl_witness.e35) [concrete]
// CHECK:STDOUT:   %Optional.7ea: type = class_type @Optional, @Optional(%OptionalStorage.facet.202) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.c02: <specific function> = specific_impl_function %impl.elem3.12b, @Iterate.WithSelf.Next(%Iterate.facet.9e4) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.171: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.202) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.ccf: %Optional.HasValue.type.171 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.ddd: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.202) [concrete]
// CHECK:STDOUT:   %Optional.Get.091: %Optional.Get.type.ddd = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.315: <specific function> = specific_function %Optional.HasValue.ccf, @Optional.HasValue(%OptionalStorage.facet.202) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.a80: <specific function> = specific_function %Optional.Get.091, @Optional.Get(%OptionalStorage.facet.202) [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc68 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.8: type = fn_type @DestroyImpl.WithSelf.Op.loc68 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.8: %DestroyImpl.WithSelf.Op.type.dc99b6.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.8: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.8), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.538: %Destroy.type = facet_value %Optional.7ea, (%custom_witness.d60edf.9, %custom_witness.07e1bc.8) [concrete]
// CHECK:STDOUT:   %MutableRange: type = class_type @MutableRange [concrete]
// CHECK:STDOUT:   %pattern_type.992: type = pattern_type %MutableRange [concrete]
// CHECK:STDOUT:   %.26519c.1: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.1: <witness> = complete_type_witness %.26519c.1 [concrete]
// CHECK:STDOUT:   %Iterator: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Begin.type: type = fn_type @Begin [concrete]
// CHECK:STDOUT:   %Begin: %Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %End.type: type = fn_type @End [concrete]
// CHECK:STDOUT:   %End: %End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.526: <witness> = custom_witness (%Iterator, %Iterator, %Begin, %End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.type: type = fn_type @Iterator.cpp_destructor [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor: %Iterator.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d29: <witness> = custom_witness (%Iterator.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.9: type = fn_type @DestroyImpl.WithSelf.Op.loc75 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.9: %DestroyImpl.WithSelf.Op.type.dc99b6.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.9: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.9), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.17a24c.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.3660bf.1: %Iterator.Op.type.17a24c.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.8bc: <witness> = custom_witness (%f64.761, %Iterator.Op.3660bf.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.17a24c.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.3660bf.2: %Iterator.Op.type.17a24c.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b81: <witness> = custom_witness (%Iterator.Op.3660bf.2), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b6f: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Iterator) [concrete]
// CHECK:STDOUT:   %facet_value.92e: %CppRange_where.type.4d3 = facet_value %MutableRange, (%custom_witness.d29, %custom_witness.07e1bc.9, %custom_witness.d60edf.4, %custom_witness.07e1bc.4, %Copy.impl_witness.d03, %custom_witness.d29, %custom_witness.07e1bc.9, %custom_witness.8bc, %custom_witness.b81, %custom_witness.b6f, %custom_witness.526) [concrete]
// CHECK:STDOUT:   %tuple.type.edd: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.10: type = fn_type @DestroyImpl.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.10: %DestroyImpl.WithSelf.Op.type.dc99b6.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.10: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.10), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.887: %Destroy.type = facet_value %tuple.type.edd, (%custom_witness.d60edf.10, %custom_witness.07e1bc.10) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.150: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.92e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.f4f: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.92e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.6f5: %T.as_type.as.Iterate.impl.NewCursor.type.f4f = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.efe: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.92e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.3ea: %T.as_type.as.Iterate.impl.Next.type.efe = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.9a8: %Iterate_where.type.7ce = facet_value %MutableRange, (%Iterate.impl_witness.150) [concrete]
// CHECK:STDOUT:   %r.param_patt.aeb: %pattern_type.992 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.892: %pattern_type.992 = wrapper_binding_pattern r, %r.param_patt.aeb [concrete]
// CHECK:STDOUT:   %Iterate.facet.ce2: %Iterate.type = facet_value %MutableRange, (%Iterate.impl_witness.150) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.bd4: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.ce2) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.1d2: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.ce2) [concrete]
// CHECK:STDOUT:   %.e10: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.bd4, %Iterate.facet.ce2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.6f5, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.92e) [concrete]
// CHECK:STDOUT:   %.bf1: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.1d2, %Iterate.facet.ce2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.3ea, @T.as_type.as.Iterate.impl.Next(%facet_value.92e) [concrete]
// CHECK:STDOUT:   %complete_type.2cb: <witness> = complete_type_witness %tuple.type.edd [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.ddb: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.887) [concrete]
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
// CHECK:STDOUT: generic fn @TestIterate(%R.loc64_17.2: %Iterate_where.type.7ce) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc64_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.030)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc64_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.9e4)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.1ec)]
// CHECK:STDOUT:   %.loc68_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc68_19.17 (constants.%.8fa)]
// CHECK:STDOUT:   %impl.elem2.loc68_19.2: @TestIterate.%.loc68_19.17 (%.8fa) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc68_19.2 (constants.%impl.elem2.cbb)]
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.3: <specific function> = specific_impl_function %impl.elem2.loc68_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc68_19.3 (constants.%specific_impl_fn.13d)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.f6b)]
// CHECK:STDOUT:   %.loc68_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc68_19.18 (constants.%.3c6)]
// CHECK:STDOUT:   %impl.elem3.loc68_19.2: @TestIterate.%.loc68_19.18 (%.3c6) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc68_19.2 (constants.%impl.elem3.12b)]
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.4: <specific function> = specific_impl_function %impl.elem3.loc68_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc68_19.4 (constants.%specific_impl_fn.c02)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc64_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc64_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc68_19.1: @TestIterate.%.loc68_19.17 (%.8fa) = impl_witness_access constants.%Iterate.lookup_impl_witness.030, element2 [symbolic = %impl.elem2.loc68_19.2 (constants.%impl.elem2.cbb)]
// CHECK:STDOUT:     %bound_method.loc68_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc68_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc68_19.1: <specific function> = specific_impl_function %impl.elem2.loc68_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.9e4) [symbolic = %specific_impl_fn.loc68_19.3 (constants.%specific_impl_fn.13d)]
// CHECK:STDOUT:     %bound_method.loc68_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc68_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.30f) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.30f) to %var = call %bound_method.loc68_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc68_19.1: @TestIterate.%.loc68_19.18 (%.3c6) = impl_witness_access constants.%Iterate.lookup_impl_witness.030, element3 [symbolic = %impl.elem3.loc68_19.2 (constants.%impl.elem3.12b)]
// CHECK:STDOUT:     %bound_method.loc68_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc68_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc68_19.2: <specific function> = specific_impl_function %impl.elem3.loc68_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.9e4) [symbolic = %specific_impl_fn.loc68_19.4 (constants.%specific_impl_fn.c02)]
// CHECK:STDOUT:     %bound_method.loc68_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc68_19.2
// CHECK:STDOUT:     %.loc68_19.1: ref %Optional.7ea = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.7ea to %.loc68_19.1 = call %bound_method.loc68_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc68_19.2: ref %Optional.7ea = temporary %.loc68_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc68_19.3: %Optional.HasValue.type.171 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.HasValue.ccf]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.171 = name_ref HasValue, %.loc68_19.3 [concrete = constants.%Optional.HasValue.ccf]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc68_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.HasValue.specific_fn.315]
// CHECK:STDOUT:     %bound_method.loc68_19.5: <bound method> = bound_method %.loc68_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc68_19.4: %Optional.7ea = acquire_value %.loc68_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc68_19.5(%.loc68_19.4)
// CHECK:STDOUT:     %.loc68_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc68_19.6: bool = converted %Optional.HasValue.call, %.loc68_19.5
// CHECK:STDOUT:     if %.loc68_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc68_19.7: %Optional.Get.type.ddd = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.Get.091]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.ddd = name_ref Get, %.loc68_19.7 [concrete = constants.%Optional.Get.091]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc68_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.Get.specific_fn.a80]
// CHECK:STDOUT:     %bound_method.loc68_19.6: <bound method> = bound_method %.loc68_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc68_19.8: %Optional.7ea = acquire_value %.loc68_19.2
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
// CHECK:STDOUT:     %Destroy.facet.loc68_19.1: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %.loc68_19.11: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc68_19.1 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %Destroy.facet.loc68_19.2: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %.loc68_19.12: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc68_19.2 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc68_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc68_19.3: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %.loc68_19.13: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc68_19.3 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %Destroy.facet.loc68_19.4: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     %.loc68_19.14: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc68_19.4 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc68_19.2)
// CHECK:STDOUT:     %.loc68_19.15: %Destroy.type = converted constants.%as_type.30f, constants.%impl.elem1.7af [symbolic = %impl.elem1 (constants.%impl.elem1.7af)]
// CHECK:STDOUT:     %.loc68_19.16: %Destroy.type = converted constants.%as_type.30f, constants.%impl.elem1.7af [symbolic = %impl.elem1 (constants.%impl.elem1.7af)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc68(%self.param: ref %Optional.7ea) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc68_19.1: ref %DefaultOptionalStorage.ba7 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc68_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.ba7, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.025) [concrete = constants.%Destroy.facet.d60]
// CHECK:STDOUT:   %.loc68_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.ba7, %Destroy.facet.loc68_19.1 [concrete = constants.%Destroy.facet.d60]
// CHECK:STDOUT:   %Destroy.facet.loc68_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.ba7, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.025) [concrete = constants.%Destroy.facet.d60]
// CHECK:STDOUT:   %.loc68_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.ba7, %Destroy.facet.loc68_19.2 [concrete = constants.%Destroy.facet.d60]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc68_19.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc68(%self.param: ref %Optional.7ea) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%m.param: ref %MutableRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %m.ref: ref %MutableRange = name_ref m, %m
// CHECK:STDOUT:   %impl.elem2: %.e10 = impl_witness_access constants.%Iterate.impl_witness.150, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.6f5]
// CHECK:STDOUT:   %bound_method.loc82_19.1: <bound method> = bound_method %m.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc82_19.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.92e) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc82_19.2: <bound method> = bound_method %m.ref, %specific_fn.loc82_19.1
// CHECK:STDOUT:   %var: ref %tuple.type.edd = var_storage invalid
// CHECK:STDOUT:   %.loc82_18.1: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.edd to %var = call %bound_method.loc82_19.2(%.loc82_18.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.bf1 = impl_witness_access constants.%Iterate.impl_witness.150, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.3ea]
// CHECK:STDOUT:   %bound_method.loc82_19.3: <bound method> = bound_method %m.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc82_19.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.92e) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc82_19.4: <bound method> = bound_method %m.ref, %specific_fn.loc82_19.2
// CHECK:STDOUT:   %.loc82_19.1: ref %Optional.7ea = temporary_storage
// CHECK:STDOUT:   %.loc82_18.2: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.7ea to %.loc82_19.1 = call %bound_method.loc82_19.4(%.loc82_18.2, %var)
// CHECK:STDOUT:   %.loc82_19.2: ref %Optional.7ea = temporary %.loc82_19.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc82_19.3: %Optional.HasValue.type.171 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.HasValue.ccf]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.171 = name_ref HasValue, %.loc82_19.3 [concrete = constants.%Optional.HasValue.ccf]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc82_19.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.HasValue.specific_fn.315]
// CHECK:STDOUT:   %bound_method.loc82_19.5: <bound method> = bound_method %.loc82_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc82_19.4: %Optional.7ea = acquire_value %.loc82_19.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc82_19.5(%.loc82_19.4)
// CHECK:STDOUT:   %.loc82_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc82_19.6: bool = converted %Optional.HasValue.call, %.loc82_19.5
// CHECK:STDOUT:   if %.loc82_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc82_19.7: %Optional.Get.type.ddd = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.Get.091]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.ddd = name_ref Get, %.loc82_19.7 [concrete = constants.%Optional.Get.091]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc82_19.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.202) [concrete = constants.%Optional.Get.specific_fn.a80]
// CHECK:STDOUT:   %bound_method.loc82_19.6: <bound method> = bound_method %.loc82_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc82_19.8: %Optional.7ea = acquire_value %.loc82_19.2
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
// CHECK:STDOUT:   %Destroy.facet.loc82_19.1: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %.loc82_19.11: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc82_19.1 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.2: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %.loc82_19.12: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc82_19.2 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc82_19.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc82_19.3: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %.loc82_19.13: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc82_19.3 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.4: %Destroy.type = facet_value constants.%Optional.7ea, (constants.%custom_witness.d60edf.9, constants.%custom_witness.07e1bc.8) [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   %.loc82_19.14: %Destroy.type = converted constants.%Optional.7ea, %Destroy.facet.loc82_19.4 [concrete = constants.%Destroy.facet.538]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc82_19.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc64_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc64_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc64_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.de8
// CHECK:STDOUT:   %r.param_patt.loc64_59.2 => constants.%r.param_patt.9e1
// CHECK:STDOUT:   %r.patt.loc64_59.2 => constants.%r.patt.2b5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.9a8) {
// CHECK:STDOUT:   %R.patt.loc64_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc64_17.1 => constants.%facet_value.9a8
// CHECK:STDOUT:   %R.as_type.loc64_61.1 => constants.%MutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.992
// CHECK:STDOUT:   %r.param_patt.loc64_59.2 => constants.%r.param_patt.aeb
// CHECK:STDOUT:   %r.patt.loc64_59.2 => constants.%r.patt.892
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc64 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.150
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.ce2
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.bd4
// CHECK:STDOUT:   %.loc68_19.17 => constants.%.e10
// CHECK:STDOUT:   %impl.elem2.loc68_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.6f5
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.887
// CHECK:STDOUT:   %as_type => constants.%tuple.type.edd
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.2cb
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.1d2
// CHECK:STDOUT:   %.loc68_19.18 => constants.%.bf1
// CHECK:STDOUT:   %impl.elem3.loc68_19.2 => constants.%T.as_type.as.Iterate.impl.Next.3ea
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.ddb
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- adl_returns_different_types.carbon = $adl_returns_different_types
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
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
// CHECK:STDOUT:   %pattern_type.c43: type = pattern_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.cpp_destructor.type: type = fn_type @ValueType.cpp_destructor [concrete]
// CHECK:STDOUT:   %ValueType.cpp_destructor: %ValueType.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ed7: <witness> = custom_witness (%ValueType.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.3: type = fn_type @DestroyImpl.WithSelf.Op.loc27 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.3: %DestroyImpl.WithSelf.Op.type.dc99b6.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.3: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.3), @DestroyImpl [concrete]
// CHECK:STDOUT:   %const.dd6: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.69c: type = ptr_type %const.dd6 [concrete]
// CHECK:STDOUT:   %ptr.233: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type: type = fn_type @ValueType.Op [concrete]
// CHECK:STDOUT:   %ValueType.Op: %ValueType.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b11: <witness> = custom_witness (%ValueType.Op), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.1f1: %facet_type.130 = facet_value %ValueType, (%custom_witness.ed7, %custom_witness.07e1bc.3, %custom_witness.b11) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.bf4: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.1f1> [concrete]
// CHECK:STDOUT:   %pattern_type.4d2: type = pattern_type %Iterate_where.type.bf4 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.4d2 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.bf4 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.0f2: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.096: %pattern_type.0f2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.d51: %pattern_type.0f2 = wrapper_binding_pattern r, %r.param_patt.096 [symbolic]
// CHECK:STDOUT:   %i.patt.7b3: %pattern_type.c43 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.754: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.563: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.754) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.3fc: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.563) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.150: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.563) [symbolic]
// CHECK:STDOUT:   %.b8c: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.3fc, %Iterate.facet.563 [symbolic]
// CHECK:STDOUT:   %impl.elem2.557: %.b8c = impl_witness_access %Iterate.lookup_impl_witness.754, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.d44: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.754, element1 [symbolic]
// CHECK:STDOUT:   %as_type.28f: type = facet_access_type %impl.elem1.d44 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.da1: <specific function> = specific_impl_function %impl.elem2.557, @Iterate.WithSelf.NewCursor(%Iterate.facet.563) [symbolic]
// CHECK:STDOUT:   %.fbf: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.150, %Iterate.facet.563 [symbolic]
// CHECK:STDOUT:   %impl.elem3.233: %.fbf = impl_witness_access %Iterate.lookup_impl_witness.754, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.99d: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.1f1) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.9d2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.1f1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.6: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.6: %SubobjectDestroy.WithSelf.Op.type.2cb159.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.0ae: %Destroy.type = facet_value %DefaultOptionalStorage.99d, (%custom_witness.d60edf.6, %DestroyImpl.impl_witness.9d2) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.d68: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.1f1) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.f26: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.d68) [concrete]
// CHECK:STDOUT:   %Optional.afc: type = class_type @Optional, @Optional(%OptionalStorage.facet.f26) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.5d8: <specific function> = specific_impl_function %impl.elem3.233, @Iterate.WithSelf.Next(%Iterate.facet.563) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.c4b: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.f26) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.4b5: %Optional.HasValue.type.c4b = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.98b: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.f26) [concrete]
// CHECK:STDOUT:   %Optional.Get.ab5: %Optional.Get.type.98b = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.f5f: <specific function> = specific_function %Optional.HasValue.4b5, @Optional.HasValue(%OptionalStorage.facet.f26) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.2a3: <specific function> = specific_function %Optional.Get.ab5, @Optional.Get(%OptionalStorage.facet.f26) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc31 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.7: type = fn_type @DestroyImpl.WithSelf.Op.loc31 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.7: %DestroyImpl.WithSelf.Op.type.dc99b6.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.7: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.7), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.774: %Destroy.type = facet_value %Optional.afc, (%custom_witness.d60edf.7, %custom_witness.07e1bc.7) [concrete]
// CHECK:STDOUT:   %ConstRange: type = class_type @ConstRange [concrete]
// CHECK:STDOUT:   %pattern_type.c1d: type = pattern_type %ConstRange [concrete]
// CHECK:STDOUT:   %.26519c.2: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.2: <witness> = complete_type_witness %.26519c.2 [concrete]
// CHECK:STDOUT:   %Iterator: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Sentinel: type = class_type @Sentinel.1 [concrete]
// CHECK:STDOUT:   %Begin.type: type = fn_type @Begin [concrete]
// CHECK:STDOUT:   %Begin: %Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %End.type: type = fn_type @End [concrete]
// CHECK:STDOUT:   %End: %End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.db4: <witness> = custom_witness (%Iterator, %Sentinel, %Begin, %End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Sentinel.cpp_destructor.type: type = fn_type @Sentinel.cpp_destructor [concrete]
// CHECK:STDOUT:   %Sentinel.cpp_destructor: %Sentinel.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.595: <witness> = custom_witness (%Sentinel.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.8: type = fn_type @DestroyImpl.WithSelf.Op.loc38_16.1 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.8: %DestroyImpl.WithSelf.Op.type.dc99b6.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.8: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.8), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.1: %Iterator.Op.type.1ddfc7.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d25: <witness> = custom_witness (%ValueType, %Iterator.Op.99145f.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.type: type = fn_type @Iterator.cpp_destructor [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor: %Iterator.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.f60: <witness> = custom_witness (%Iterator.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.9: type = fn_type @DestroyImpl.WithSelf.Op.loc38_16.2 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.9: %DestroyImpl.WithSelf.Op.type.dc99b6.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.9: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.9), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.2: %Iterator.Op.type.1ddfc7.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.cee: <witness> = custom_witness (%Iterator.Op.99145f.2), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0d1: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Sentinel) [concrete]
// CHECK:STDOUT:   %facet_value.f58: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.595, %custom_witness.07e1bc.8, %custom_witness.ed7, %custom_witness.07e1bc.3, %custom_witness.b11, %custom_witness.f60, %custom_witness.07e1bc.9, %custom_witness.d25, %custom_witness.cee, %custom_witness.0d1, %custom_witness.db4) [concrete]
// CHECK:STDOUT:   %tuple.type.f39: type = tuple_type (%Iterator, %Sentinel) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.10: type = fn_type @DestroyImpl.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.10: %DestroyImpl.WithSelf.Op.type.dc99b6.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.10: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.10), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.c69: %Destroy.type = facet_value %tuple.type.f39, (%custom_witness.d60edf.8, %custom_witness.07e1bc.10) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.511: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.f58) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.53c: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.f58) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.885: %T.as_type.as.Iterate.impl.NewCursor.type.53c = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.4f2: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.f58) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.0f8: %T.as_type.as.Iterate.impl.Next.type.4f2 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.7ec: %Iterate_where.type.bf4 = facet_value %ConstRange, (%Iterate.impl_witness.511) [concrete]
// CHECK:STDOUT:   %r.param_patt.ac5: %pattern_type.c1d = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.97f: %pattern_type.c1d = wrapper_binding_pattern r, %r.param_patt.ac5 [concrete]
// CHECK:STDOUT:   %Iterate.facet.e9e: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.511) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.f27: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.e9e) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.11e: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.e9e) [concrete]
// CHECK:STDOUT:   %.825: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.f27, %Iterate.facet.e9e [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.885, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.f58) [concrete]
// CHECK:STDOUT:   %.98e8: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.11e, %Iterate.facet.e9e [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.0f8, @T.as_type.as.Iterate.impl.Next(%facet_value.f58) [concrete]
// CHECK:STDOUT:   %complete_type.1a7: <witness> = complete_type_witness %tuple.type.f39 [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.b7e: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.c69) [concrete]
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
// CHECK:STDOUT: generic fn @TestIterate(%R.loc27_17.2: %Iterate_where.type.bf4) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc27_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.754)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc27_79.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.563)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.3fc)]
// CHECK:STDOUT:   %.loc31_37.18: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc31_37.18 (constants.%.b8c)]
// CHECK:STDOUT:   %impl.elem2.loc31_37.2: @TestIterate.%.loc31_37.18 (%.b8c) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc31_37.2 (constants.%impl.elem2.557)]
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.3: <specific function> = specific_impl_function %impl.elem2.loc31_37.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc31_37.3 (constants.%specific_impl_fn.da1)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.150)]
// CHECK:STDOUT:   %.loc31_37.19: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc31_37.19 (constants.%.fbf)]
// CHECK:STDOUT:   %impl.elem3.loc31_37.2: @TestIterate.%.loc31_37.19 (%.fbf) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc31_37.2 (constants.%impl.elem3.233)]
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.4: <specific function> = specific_impl_function %impl.elem3.loc31_37.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc31_37.4 (constants.%specific_impl_fn.5d8)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc27_79.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.c43 = value_binding_pattern i [concrete = constants.%i.patt.7b3]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc27_79.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc31_37.1: @TestIterate.%.loc31_37.18 (%.b8c) = impl_witness_access constants.%Iterate.lookup_impl_witness.754, element2 [symbolic = %impl.elem2.loc31_37.2 (constants.%impl.elem2.557)]
// CHECK:STDOUT:     %bound_method.loc31_37.1: <bound method> = bound_method %r.ref, %impl.elem2.loc31_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc31_37.1: <specific function> = specific_impl_function %impl.elem2.loc31_37.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.563) [symbolic = %specific_impl_fn.loc31_37.3 (constants.%specific_impl_fn.da1)]
// CHECK:STDOUT:     %bound_method.loc31_37.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc31_37.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.28f) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.28f) to %var = call %bound_method.loc31_37.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc31_37.1: @TestIterate.%.loc31_37.19 (%.fbf) = impl_witness_access constants.%Iterate.lookup_impl_witness.754, element3 [symbolic = %impl.elem3.loc31_37.2 (constants.%impl.elem3.233)]
// CHECK:STDOUT:     %bound_method.loc31_37.3: <bound method> = bound_method %r.ref, %impl.elem3.loc31_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc31_37.2: <specific function> = specific_impl_function %impl.elem3.loc31_37.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.563) [symbolic = %specific_impl_fn.loc31_37.4 (constants.%specific_impl_fn.5d8)]
// CHECK:STDOUT:     %bound_method.loc31_37.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc31_37.2
// CHECK:STDOUT:     %.loc31_37.1: ref %Optional.afc = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.afc to %.loc31_37.1 = call %bound_method.loc31_37.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc31_37.2: ref %Optional.afc = temporary %.loc31_37.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc31_37.3: %Optional.HasValue.type.c4b = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.f26) [concrete = constants.%Optional.HasValue.4b5]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.c4b = name_ref HasValue, %.loc31_37.3 [concrete = constants.%Optional.HasValue.4b5]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc31_37.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.f26) [concrete = constants.%Optional.HasValue.specific_fn.f5f]
// CHECK:STDOUT:     %bound_method.loc31_37.5: <bound method> = bound_method %.loc31_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc31_37.4: %Optional.afc = acquire_value %.loc31_37.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc31_37.5(%.loc31_37.4)
// CHECK:STDOUT:     %.loc31_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc31_37.6: bool = converted %Optional.HasValue.call, %.loc31_37.5
// CHECK:STDOUT:     if %.loc31_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc31_37.7: %Optional.Get.type.98b = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.f26) [concrete = constants.%Optional.Get.ab5]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.98b = name_ref Get, %.loc31_37.7 [concrete = constants.%Optional.Get.ab5]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc31_37.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.f26) [concrete = constants.%Optional.Get.specific_fn.2a3]
// CHECK:STDOUT:     %bound_method.loc31_37.6: <bound method> = bound_method %.loc31_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc31_37.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc31_37.9: %Optional.afc = acquire_value %.loc31_37.2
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
// CHECK:STDOUT:     %Destroy.facet.loc31_37.1: %Destroy.type = facet_value constants.%Optional.afc, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:     %.loc31_37.12: %Destroy.type = converted constants.%Optional.afc, %Destroy.facet.loc31_37.1 [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.2: %Destroy.type = facet_value constants.%Optional.afc, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:     %.loc31_37.13: %Destroy.type = converted constants.%Optional.afc, %Destroy.facet.loc31_37.2 [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc31_37.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc31_37.3: %Destroy.type = facet_value constants.%Optional.afc, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:     %.loc31_37.14: %Destroy.type = converted constants.%Optional.afc, %Destroy.facet.loc31_37.3 [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.4: %Destroy.type = facet_value constants.%Optional.afc, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:     %.loc31_37.15: %Destroy.type = converted constants.%Optional.afc, %Destroy.facet.loc31_37.4 [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc31_37.2)
// CHECK:STDOUT:     %.loc31_37.16: %Destroy.type = converted constants.%as_type.28f, constants.%impl.elem1.d44 [symbolic = %impl.elem1 (constants.%impl.elem1.d44)]
// CHECK:STDOUT:     %.loc31_37.17: %Destroy.type = converted constants.%as_type.28f, constants.%impl.elem1.d44 [symbolic = %impl.elem1 (constants.%impl.elem1.d44)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31(%self.param: ref %Optional.afc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc31_37.1: ref %DefaultOptionalStorage.99d = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc31_37.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.99d, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.9d2) [concrete = constants.%Destroy.facet.0ae]
// CHECK:STDOUT:   %.loc31_37.2: %Destroy.type = converted constants.%DefaultOptionalStorage.99d, %Destroy.facet.loc31_37.1 [concrete = constants.%Destroy.facet.0ae]
// CHECK:STDOUT:   %Destroy.facet.loc31_37.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.99d, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.9d2) [concrete = constants.%Destroy.facet.0ae]
// CHECK:STDOUT:   %.loc31_37.3: %Destroy.type = converted constants.%DefaultOptionalStorage.99d, %Destroy.facet.loc31_37.2 [concrete = constants.%Destroy.facet.0ae]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc31_37.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc31(%self.param: ref %Optional.afc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%c.param: %ConstRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt: %pattern_type.c43 = value_binding_pattern i [concrete = constants.%i.patt.7b3]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %ConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2: %.825 = impl_witness_access constants.%Iterate.impl_witness.511, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.885]
// CHECK:STDOUT:   %bound_method.loc45_37.1: <bound method> = bound_method %c.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc45_37.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.f58) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_37.2: <bound method> = bound_method %c.ref, %specific_fn.loc45_37.1
// CHECK:STDOUT:   %var: ref %tuple.type.f39 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.f39 to %var = call %bound_method.loc45_37.2(%c.ref)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.98e8 = impl_witness_access constants.%Iterate.impl_witness.511, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.0f8]
// CHECK:STDOUT:   %bound_method.loc45_37.3: <bound method> = bound_method %c.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc45_37.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.f58) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_37.4: <bound method> = bound_method %c.ref, %specific_fn.loc45_37.2
// CHECK:STDOUT:   %.loc45_37.1: ref %Optional.afc = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.afc to %.loc45_37.1 = call %bound_method.loc45_37.4(%c.ref, %var)
// CHECK:STDOUT:   %.loc45_37.2: ref %Optional.afc = temporary %.loc45_37.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc45_37.3: %Optional.HasValue.type.c4b = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.f26) [concrete = constants.%Optional.HasValue.4b5]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.c4b = name_ref HasValue, %.loc45_37.3 [concrete = constants.%Optional.HasValue.4b5]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc45_37.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.f26) [concrete = constants.%Optional.HasValue.specific_fn.f5f]
// CHECK:STDOUT:   %bound_method.loc45_37.5: <bound method> = bound_method %.loc45_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc45_37.4: %Optional.afc = acquire_value %.loc45_37.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc45_37.5(%.loc45_37.4)
// CHECK:STDOUT:   %.loc45_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc45_37.6: bool = converted %Optional.HasValue.call, %.loc45_37.5
// CHECK:STDOUT:   if %.loc45_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc45_37.7: %Optional.Get.type.98b = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.f26) [concrete = constants.%Optional.Get.ab5]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.98b = name_ref Get, %.loc45_37.7 [concrete = constants.%Optional.Get.ab5]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc45_37.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.f26) [concrete = constants.%Optional.Get.specific_fn.2a3]
// CHECK:STDOUT:   %bound_method.loc45_37.6: <bound method> = bound_method %.loc45_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc45_37.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:   %.loc45_37.9: %Optional.afc = acquire_value %.loc45_37.2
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
// CHECK:STDOUT:   %Destroy.facet.loc45_37.1: %Destroy.type = facet_value constants.%Optional.afc, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:   %.loc45_37.12: %Destroy.type = converted constants.%Optional.afc, %Destroy.facet.loc45_37.1 [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.2: %Destroy.type = facet_value constants.%Optional.afc, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:   %.loc45_37.13: %Destroy.type = converted constants.%Optional.afc, %Destroy.facet.loc45_37.2 [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc45_37.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc45_37.3: %Destroy.type = facet_value constants.%Optional.afc, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:   %.loc45_37.14: %Destroy.type = converted constants.%Optional.afc, %Destroy.facet.loc45_37.3 [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.4: %Destroy.type = facet_value constants.%Optional.afc, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:   %.loc45_37.15: %Destroy.type = converted constants.%Optional.afc, %Destroy.facet.loc45_37.4 [concrete = constants.%Destroy.facet.774]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc45_37.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc27_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc27_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc27_79.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.0f2
// CHECK:STDOUT:   %r.param_patt.loc27_77.2 => constants.%r.param_patt.096
// CHECK:STDOUT:   %r.patt.loc27_77.2 => constants.%r.patt.d51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.7ec) {
// CHECK:STDOUT:   %R.patt.loc27_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc27_17.1 => constants.%facet_value.7ec
// CHECK:STDOUT:   %R.as_type.loc27_79.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c1d
// CHECK:STDOUT:   %r.param_patt.loc27_77.2 => constants.%r.param_patt.ac5
// CHECK:STDOUT:   %r.patt.loc27_77.2 => constants.%r.patt.97f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.511
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.e9e
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.f27
// CHECK:STDOUT:   %.loc31_37.18 => constants.%.825
// CHECK:STDOUT:   %impl.elem2.loc31_37.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.885
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.c69
// CHECK:STDOUT:   %as_type => constants.%tuple.type.f39
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.1a7
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.11e
// CHECK:STDOUT:   %.loc31_37.19 => constants.%.98e8
// CHECK:STDOUT:   %impl.elem3.loc31_37.2 => constants.%T.as_type.as.Iterate.impl.Next.0f8
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.b7e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_todo_adl_returns_different_types_mutable.carbon = $fail_todo_adl_returns_different_types_mutable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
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
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %ValueType: type = class_type @ValueType [concrete]
// CHECK:STDOUT:   %pattern_type.d2d: type = pattern_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.cpp_destructor.type: type = fn_type @ValueType.cpp_destructor [concrete]
// CHECK:STDOUT:   %ValueType.cpp_destructor: %ValueType.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.f1f: <witness> = custom_witness (%ValueType.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.3: type = fn_type @DestroyImpl.WithSelf.Op.loc69 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.3: %DestroyImpl.WithSelf.Op.type.dc99b6.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.3: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.3), @DestroyImpl [concrete]
// CHECK:STDOUT:   %const.91f: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.5f4: type = ptr_type %const.91f [concrete]
// CHECK:STDOUT:   %ptr.9c6: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type: type = fn_type @ValueType.Op [concrete]
// CHECK:STDOUT:   %ValueType.Op: %ValueType.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.57b: <witness> = custom_witness (%ValueType.Op), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.4a4: %facet_type.130 = facet_value %ValueType, (%custom_witness.f1f, %custom_witness.07e1bc.3, %custom_witness.57b) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.e2b: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.4a4> [concrete]
// CHECK:STDOUT:   %pattern_type.ea0: type = pattern_type %Iterate_where.type.e2b [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.ea0 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.e2b = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.4b7: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.4b7 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt: %pattern_type.4b7 = wrapper_binding_pattern r, %r.param_patt [symbolic]
// CHECK:STDOUT:   %i.patt.479: %pattern_type.d2d = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.a8b: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.483: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.a8b) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.948: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.483) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.0f7: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.483) [symbolic]
// CHECK:STDOUT:   %.9b2: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.948, %Iterate.facet.483 [symbolic]
// CHECK:STDOUT:   %impl.elem2.401: %.9b2 = impl_witness_access %Iterate.lookup_impl_witness.a8b, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.839: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.a8b, element1 [symbolic]
// CHECK:STDOUT:   %as_type.c98: type = facet_access_type %impl.elem1.839 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.464: <specific function> = specific_impl_function %impl.elem2.401, @Iterate.WithSelf.NewCursor(%Iterate.facet.483) [symbolic]
// CHECK:STDOUT:   %.4af: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.0f7, %Iterate.facet.483 [symbolic]
// CHECK:STDOUT:   %impl.elem3.a9c: %.4af = impl_witness_access %Iterate.lookup_impl_witness.a8b, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6ae: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.4a4) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.02d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.4a4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.6: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.6: %SubobjectDestroy.WithSelf.Op.type.2cb159.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.35d: %Destroy.type = facet_value %DefaultOptionalStorage.6ae, (%custom_witness.d60edf.6, %DestroyImpl.impl_witness.02d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.627: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.4a4) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.a15: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.627) [concrete]
// CHECK:STDOUT:   %Optional.7f4: type = class_type @Optional, @Optional(%OptionalStorage.facet.a15) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.317: <specific function> = specific_impl_function %impl.elem3.a9c, @Iterate.WithSelf.Next(%Iterate.facet.483) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.934: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.a15) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.d98: %Optional.HasValue.type.934 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.aa0: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.a15) [concrete]
// CHECK:STDOUT:   %Optional.Get.af5: %Optional.Get.type.aa0 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.228: <specific function> = specific_function %Optional.HasValue.d98, @Optional.HasValue(%OptionalStorage.facet.a15) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.af5, @Optional.Get(%OptionalStorage.facet.a15) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc73 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.7: type = fn_type @DestroyImpl.WithSelf.Op.loc73 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.7: %DestroyImpl.WithSelf.Op.type.dc99b6.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.7: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.7), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.67c: %Destroy.type = facet_value %Optional.7f4, (%custom_witness.d60edf.7, %custom_witness.07e1bc.7) [concrete]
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
// CHECK:STDOUT: generic fn @TestIterate(%R.loc69_17.2: %Iterate_where.type.e2b) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc69_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.a8b)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc69_86.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.483)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.948)]
// CHECK:STDOUT:   %.loc73_44.18: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc73_44.18 (constants.%.9b2)]
// CHECK:STDOUT:   %impl.elem2.loc73_44.2: @TestIterate.%.loc73_44.18 (%.9b2) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc73_44.2 (constants.%impl.elem2.401)]
// CHECK:STDOUT:   %specific_impl_fn.loc73_44.3: <specific function> = specific_impl_function %impl.elem2.loc73_44.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc73_44.3 (constants.%specific_impl_fn.464)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.0f7)]
// CHECK:STDOUT:   %.loc73_44.19: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc73_44.19 (constants.%.4af)]
// CHECK:STDOUT:   %impl.elem3.loc73_44.2: @TestIterate.%.loc73_44.19 (%.4af) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc73_44.2 (constants.%impl.elem3.a9c)]
// CHECK:STDOUT:   %specific_impl_fn.loc73_44.4: <specific function> = specific_impl_function %impl.elem3.loc73_44.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc73_44.4 (constants.%specific_impl_fn.317)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc69_86.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.d2d = value_binding_pattern i [concrete = constants.%i.patt.479]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc69_86.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc73_44.1: @TestIterate.%.loc73_44.18 (%.9b2) = impl_witness_access constants.%Iterate.lookup_impl_witness.a8b, element2 [symbolic = %impl.elem2.loc73_44.2 (constants.%impl.elem2.401)]
// CHECK:STDOUT:     %bound_method.loc73_44.1: <bound method> = bound_method %r.ref, %impl.elem2.loc73_44.1
// CHECK:STDOUT:     %specific_impl_fn.loc73_44.1: <specific function> = specific_impl_function %impl.elem2.loc73_44.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.483) [symbolic = %specific_impl_fn.loc73_44.3 (constants.%specific_impl_fn.464)]
// CHECK:STDOUT:     %bound_method.loc73_44.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc73_44.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.c98) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.c98) to %var = call %bound_method.loc73_44.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc73_44.1: @TestIterate.%.loc73_44.19 (%.4af) = impl_witness_access constants.%Iterate.lookup_impl_witness.a8b, element3 [symbolic = %impl.elem3.loc73_44.2 (constants.%impl.elem3.a9c)]
// CHECK:STDOUT:     %bound_method.loc73_44.3: <bound method> = bound_method %r.ref, %impl.elem3.loc73_44.1
// CHECK:STDOUT:     %specific_impl_fn.loc73_44.2: <specific function> = specific_impl_function %impl.elem3.loc73_44.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.483) [symbolic = %specific_impl_fn.loc73_44.4 (constants.%specific_impl_fn.317)]
// CHECK:STDOUT:     %bound_method.loc73_44.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc73_44.2
// CHECK:STDOUT:     %.loc73_44.1: ref %Optional.7f4 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.7f4 to %.loc73_44.1 = call %bound_method.loc73_44.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc73_44.2: ref %Optional.7f4 = temporary %.loc73_44.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc73_44.3: %Optional.HasValue.type.934 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.a15) [concrete = constants.%Optional.HasValue.d98]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.934 = name_ref HasValue, %.loc73_44.3 [concrete = constants.%Optional.HasValue.d98]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc73_44.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.a15) [concrete = constants.%Optional.HasValue.specific_fn.228]
// CHECK:STDOUT:     %bound_method.loc73_44.5: <bound method> = bound_method %.loc73_44.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc73_44.4: %Optional.7f4 = acquire_value %.loc73_44.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc73_44.5(%.loc73_44.4)
// CHECK:STDOUT:     %.loc73_44.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc73_44.6: bool = converted %Optional.HasValue.call, %.loc73_44.5
// CHECK:STDOUT:     if %.loc73_44.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc73_44.7: %Optional.Get.type.aa0 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.a15) [concrete = constants.%Optional.Get.af5]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.aa0 = name_ref Get, %.loc73_44.7 [concrete = constants.%Optional.Get.af5]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc73_44.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.a15) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:     %bound_method.loc73_44.6: <bound method> = bound_method %.loc73_44.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc73_44.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc73_44.9: %Optional.7f4 = acquire_value %.loc73_44.2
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
// CHECK:STDOUT:     %Destroy.facet.loc73_44.1: %Destroy.type = facet_value constants.%Optional.7f4, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.67c]
// CHECK:STDOUT:     %.loc73_44.12: %Destroy.type = converted constants.%Optional.7f4, %Destroy.facet.loc73_44.1 [concrete = constants.%Destroy.facet.67c]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.2: %Destroy.type = facet_value constants.%Optional.7f4, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.67c]
// CHECK:STDOUT:     %.loc73_44.13: %Destroy.type = converted constants.%Optional.7f4, %Destroy.facet.loc73_44.2 [concrete = constants.%Destroy.facet.67c]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc73_44.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc73_44.3: %Destroy.type = facet_value constants.%Optional.7f4, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.67c]
// CHECK:STDOUT:     %.loc73_44.14: %Destroy.type = converted constants.%Optional.7f4, %Destroy.facet.loc73_44.3 [concrete = constants.%Destroy.facet.67c]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.4: %Destroy.type = facet_value constants.%Optional.7f4, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.67c]
// CHECK:STDOUT:     %.loc73_44.15: %Destroy.type = converted constants.%Optional.7f4, %Destroy.facet.loc73_44.4 [concrete = constants.%Destroy.facet.67c]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc73_44.2)
// CHECK:STDOUT:     %.loc73_44.16: %Destroy.type = converted constants.%as_type.c98, constants.%impl.elem1.839 [symbolic = %impl.elem1 (constants.%impl.elem1.839)]
// CHECK:STDOUT:     %.loc73_44.17: %Destroy.type = converted constants.%as_type.c98, constants.%impl.elem1.839 [symbolic = %impl.elem1 (constants.%impl.elem1.839)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc73(%self.param: ref %Optional.7f4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc73_44.1: ref %DefaultOptionalStorage.6ae = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc73_44.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.6ae, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.02d) [concrete = constants.%Destroy.facet.35d]
// CHECK:STDOUT:   %.loc73_44.2: %Destroy.type = converted constants.%DefaultOptionalStorage.6ae, %Destroy.facet.loc73_44.1 [concrete = constants.%Destroy.facet.35d]
// CHECK:STDOUT:   %Destroy.facet.loc73_44.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.6ae, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.02d) [concrete = constants.%Destroy.facet.35d]
// CHECK:STDOUT:   %.loc73_44.3: %Destroy.type = converted constants.%DefaultOptionalStorage.6ae, %Destroy.facet.loc73_44.2 [concrete = constants.%Destroy.facet.35d]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc73_44.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc73(%self.param: ref %Optional.7f4) = "no_op";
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
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4b7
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
// CHECK:STDOUT:   %pattern_type.e09: type = pattern_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.cpp_destructor.type: type = fn_type @ValueType.cpp_destructor [concrete]
// CHECK:STDOUT:   %ValueType.cpp_destructor: %ValueType.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.917: <witness> = custom_witness (%ValueType.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.3: type = fn_type @DestroyImpl.WithSelf.Op.loc77 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.3: %DestroyImpl.WithSelf.Op.type.dc99b6.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.3: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.3), @DestroyImpl [concrete]
// CHECK:STDOUT:   %const.924: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.403: type = ptr_type %const.924 [concrete]
// CHECK:STDOUT:   %ptr.6ed: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type: type = fn_type @ValueType.Op [concrete]
// CHECK:STDOUT:   %ValueType.Op: %ValueType.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.4f3: <witness> = custom_witness (%ValueType.Op), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.beb: %facet_type.130 = facet_value %ValueType, (%custom_witness.917, %custom_witness.07e1bc.3, %custom_witness.4f3) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.edf: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.beb> [concrete]
// CHECK:STDOUT:   %pattern_type.2c3: type = pattern_type %Iterate_where.type.edf [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.2c3 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.edf = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.1fa: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.82c: %pattern_type.1fa = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.c26: %pattern_type.1fa = wrapper_binding_pattern r, %r.param_patt.82c [symbolic]
// CHECK:STDOUT:   %i.patt.c34: %pattern_type.e09 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.aed: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.818: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.aed) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.49c: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.818) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.091: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.818) [symbolic]
// CHECK:STDOUT:   %.9e59: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.49c, %Iterate.facet.818 [symbolic]
// CHECK:STDOUT:   %impl.elem2.0f8: %.9e59 = impl_witness_access %Iterate.lookup_impl_witness.aed, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.2ab: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.aed, element1 [symbolic]
// CHECK:STDOUT:   %as_type.d07: type = facet_access_type %impl.elem1.2ab [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.59e: <specific function> = specific_impl_function %impl.elem2.0f8, @Iterate.WithSelf.NewCursor(%Iterate.facet.818) [symbolic]
// CHECK:STDOUT:   %.294: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.091, %Iterate.facet.818 [symbolic]
// CHECK:STDOUT:   %impl.elem3.b7b: %.294 = impl_witness_access %Iterate.lookup_impl_witness.aed, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.68c: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.beb) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6b2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.beb) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.6: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.6: %SubobjectDestroy.WithSelf.Op.type.2cb159.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.83c: %Destroy.type = facet_value %DefaultOptionalStorage.68c, (%custom_witness.d60edf.6, %DestroyImpl.impl_witness.6b2) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.6b8: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.beb) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.a86: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.6b8) [concrete]
// CHECK:STDOUT:   %Optional.b5c: type = class_type @Optional, @Optional(%OptionalStorage.facet.a86) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.685: <specific function> = specific_impl_function %impl.elem3.b7b, @Iterate.WithSelf.Next(%Iterate.facet.818) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.692: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.a86) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.46e: %Optional.HasValue.type.692 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.f3e: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.a86) [concrete]
// CHECK:STDOUT:   %Optional.Get.480: %Optional.Get.type.f3e = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.34b: <specific function> = specific_function %Optional.HasValue.46e, @Optional.HasValue(%OptionalStorage.facet.a86) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.621: <specific function> = specific_function %Optional.Get.480, @Optional.Get(%OptionalStorage.facet.a86) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc81 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.7: type = fn_type @DestroyImpl.WithSelf.Op.loc81 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.7: %DestroyImpl.WithSelf.Op.type.dc99b6.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.7: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.7), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.9a3: %Destroy.type = facet_value %Optional.b5c, (%custom_witness.d60edf.7, %custom_witness.07e1bc.7) [concrete]
// CHECK:STDOUT:   %MutableAndConstRange: type = class_type @MutableAndConstRange [concrete]
// CHECK:STDOUT:   %pattern_type.fdb: type = pattern_type %MutableAndConstRange [concrete]
// CHECK:STDOUT:   %.26519c.2: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.2: <witness> = complete_type_witness %.26519c.2 [concrete]
// CHECK:STDOUT:   %Iterator: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Begin.type: type = fn_type @Begin [concrete]
// CHECK:STDOUT:   %Begin: %Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %End.type: type = fn_type @End [concrete]
// CHECK:STDOUT:   %End: %End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.8cf: <witness> = custom_witness (%Iterator, %Iterator, %Begin, %End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor.type: type = fn_type @Iterator.cpp_destructor [concrete]
// CHECK:STDOUT:   %Iterator.cpp_destructor: %Iterator.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fea: <witness> = custom_witness (%Iterator.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.8: type = fn_type @DestroyImpl.WithSelf.Op.loc88 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.8: %DestroyImpl.WithSelf.Op.type.dc99b6.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.8: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.8), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.32188f.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.63c09f.1: %Iterator.Op.type.32188f.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0ca: <witness> = custom_witness (%ValueType, %Iterator.Op.63c09f.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.32188f.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.63c09f.2: %Iterator.Op.type.32188f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.1f5: <witness> = custom_witness (%Iterator.Op.63c09f.2), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ead: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Iterator) [concrete]
// CHECK:STDOUT:   %facet_value.8e9: %CppRange_where.type.4d3 = facet_value %MutableAndConstRange, (%custom_witness.fea, %custom_witness.07e1bc.8, %custom_witness.917, %custom_witness.07e1bc.3, %custom_witness.4f3, %custom_witness.fea, %custom_witness.07e1bc.8, %custom_witness.0ca, %custom_witness.1f5, %custom_witness.ead, %custom_witness.8cf) [concrete]
// CHECK:STDOUT:   %tuple.type.dab: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.9: type = fn_type @DestroyImpl.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.9: %DestroyImpl.WithSelf.Op.type.dc99b6.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.9: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.9), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.380: %Destroy.type = facet_value %tuple.type.dab, (%custom_witness.d60edf.8, %custom_witness.07e1bc.9) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.091: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.8e9) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.ef4: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.8e9) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.076: %T.as_type.as.Iterate.impl.NewCursor.type.ef4 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.d6c: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.8e9) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.174: %T.as_type.as.Iterate.impl.Next.type.d6c = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.f1d: %Iterate_where.type.edf = facet_value %MutableAndConstRange, (%Iterate.impl_witness.091) [concrete]
// CHECK:STDOUT:   %r.param_patt.3a6: %pattern_type.fdb = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.403: %pattern_type.fdb = wrapper_binding_pattern r, %r.param_patt.3a6 [concrete]
// CHECK:STDOUT:   %Iterate.facet.310: %Iterate.type = facet_value %MutableAndConstRange, (%Iterate.impl_witness.091) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.bbe: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.310) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.ac7: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.310) [concrete]
// CHECK:STDOUT:   %.e19: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.bbe, %Iterate.facet.310 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.076, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.8e9) [concrete]
// CHECK:STDOUT:   %.c55: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.ac7, %Iterate.facet.310 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.174, @T.as_type.as.Iterate.impl.Next(%facet_value.8e9) [concrete]
// CHECK:STDOUT:   %complete_type.2cb: <witness> = complete_type_witness %tuple.type.dab [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.8b9: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.380) [concrete]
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
// CHECK:STDOUT: generic fn @TestIterate(%R.loc77_17.2: %Iterate_where.type.edf) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc77_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.aed)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc77_83.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.818)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.49c)]
// CHECK:STDOUT:   %.loc81_41.18: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc81_41.18 (constants.%.9e59)]
// CHECK:STDOUT:   %impl.elem2.loc81_41.2: @TestIterate.%.loc81_41.18 (%.9e59) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc81_41.2 (constants.%impl.elem2.0f8)]
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.3: <specific function> = specific_impl_function %impl.elem2.loc81_41.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc81_41.3 (constants.%specific_impl_fn.59e)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.091)]
// CHECK:STDOUT:   %.loc81_41.19: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc81_41.19 (constants.%.294)]
// CHECK:STDOUT:   %impl.elem3.loc81_41.2: @TestIterate.%.loc81_41.19 (%.294) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc81_41.2 (constants.%impl.elem3.b7b)]
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.4: <specific function> = specific_impl_function %impl.elem3.loc81_41.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc81_41.4 (constants.%specific_impl_fn.685)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc77_83.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.e09 = value_binding_pattern i [concrete = constants.%i.patt.c34]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc77_83.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc81_41.1: @TestIterate.%.loc81_41.18 (%.9e59) = impl_witness_access constants.%Iterate.lookup_impl_witness.aed, element2 [symbolic = %impl.elem2.loc81_41.2 (constants.%impl.elem2.0f8)]
// CHECK:STDOUT:     %bound_method.loc81_41.1: <bound method> = bound_method %r.ref, %impl.elem2.loc81_41.1
// CHECK:STDOUT:     %specific_impl_fn.loc81_41.1: <specific function> = specific_impl_function %impl.elem2.loc81_41.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.818) [symbolic = %specific_impl_fn.loc81_41.3 (constants.%specific_impl_fn.59e)]
// CHECK:STDOUT:     %bound_method.loc81_41.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc81_41.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.d07) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.d07) to %var = call %bound_method.loc81_41.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc81_41.1: @TestIterate.%.loc81_41.19 (%.294) = impl_witness_access constants.%Iterate.lookup_impl_witness.aed, element3 [symbolic = %impl.elem3.loc81_41.2 (constants.%impl.elem3.b7b)]
// CHECK:STDOUT:     %bound_method.loc81_41.3: <bound method> = bound_method %r.ref, %impl.elem3.loc81_41.1
// CHECK:STDOUT:     %specific_impl_fn.loc81_41.2: <specific function> = specific_impl_function %impl.elem3.loc81_41.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.818) [symbolic = %specific_impl_fn.loc81_41.4 (constants.%specific_impl_fn.685)]
// CHECK:STDOUT:     %bound_method.loc81_41.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc81_41.2
// CHECK:STDOUT:     %.loc81_41.1: ref %Optional.b5c = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.b5c to %.loc81_41.1 = call %bound_method.loc81_41.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc81_41.2: ref %Optional.b5c = temporary %.loc81_41.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc81_41.3: %Optional.HasValue.type.692 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.a86) [concrete = constants.%Optional.HasValue.46e]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.692 = name_ref HasValue, %.loc81_41.3 [concrete = constants.%Optional.HasValue.46e]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc81_41.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.a86) [concrete = constants.%Optional.HasValue.specific_fn.34b]
// CHECK:STDOUT:     %bound_method.loc81_41.5: <bound method> = bound_method %.loc81_41.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc81_41.4: %Optional.b5c = acquire_value %.loc81_41.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc81_41.5(%.loc81_41.4)
// CHECK:STDOUT:     %.loc81_41.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc81_41.6: bool = converted %Optional.HasValue.call, %.loc81_41.5
// CHECK:STDOUT:     if %.loc81_41.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc81_41.7: %Optional.Get.type.f3e = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.a86) [concrete = constants.%Optional.Get.480]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.f3e = name_ref Get, %.loc81_41.7 [concrete = constants.%Optional.Get.480]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc81_41.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.a86) [concrete = constants.%Optional.Get.specific_fn.621]
// CHECK:STDOUT:     %bound_method.loc81_41.6: <bound method> = bound_method %.loc81_41.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc81_41.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc81_41.9: %Optional.b5c = acquire_value %.loc81_41.2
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
// CHECK:STDOUT:     %Destroy.facet.loc81_41.1: %Destroy.type = facet_value constants.%Optional.b5c, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:     %.loc81_41.12: %Destroy.type = converted constants.%Optional.b5c, %Destroy.facet.loc81_41.1 [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.2: %Destroy.type = facet_value constants.%Optional.b5c, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:     %.loc81_41.13: %Destroy.type = converted constants.%Optional.b5c, %Destroy.facet.loc81_41.2 [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc81_41.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc81_41.3: %Destroy.type = facet_value constants.%Optional.b5c, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:     %.loc81_41.14: %Destroy.type = converted constants.%Optional.b5c, %Destroy.facet.loc81_41.3 [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.4: %Destroy.type = facet_value constants.%Optional.b5c, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:     %.loc81_41.15: %Destroy.type = converted constants.%Optional.b5c, %Destroy.facet.loc81_41.4 [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc81_41.2)
// CHECK:STDOUT:     %.loc81_41.16: %Destroy.type = converted constants.%as_type.d07, constants.%impl.elem1.2ab [symbolic = %impl.elem1 (constants.%impl.elem1.2ab)]
// CHECK:STDOUT:     %.loc81_41.17: %Destroy.type = converted constants.%as_type.d07, constants.%impl.elem1.2ab [symbolic = %impl.elem1 (constants.%impl.elem1.2ab)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc81(%self.param: ref %Optional.b5c) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc81_41.1: ref %DefaultOptionalStorage.68c = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc81_41.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.68c, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.6b2) [concrete = constants.%Destroy.facet.83c]
// CHECK:STDOUT:   %.loc81_41.2: %Destroy.type = converted constants.%DefaultOptionalStorage.68c, %Destroy.facet.loc81_41.1 [concrete = constants.%Destroy.facet.83c]
// CHECK:STDOUT:   %Destroy.facet.loc81_41.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.68c, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.6b2) [concrete = constants.%Destroy.facet.83c]
// CHECK:STDOUT:   %.loc81_41.3: %Destroy.type = converted constants.%DefaultOptionalStorage.68c, %Destroy.facet.loc81_41.2 [concrete = constants.%Destroy.facet.83c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc81_41.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc81(%self.param: ref %Optional.b5c) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%mc.param: ref %MutableAndConstRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt: %pattern_type.e09 = value_binding_pattern i [concrete = constants.%i.patt.c34]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %mc.ref: ref %MutableAndConstRange = name_ref mc, %mc
// CHECK:STDOUT:   %impl.elem2: %.e19 = impl_witness_access constants.%Iterate.impl_witness.091, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.076]
// CHECK:STDOUT:   %bound_method.loc95_42.1: <bound method> = bound_method %mc.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc95_42.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.8e9) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc95_42.2: <bound method> = bound_method %mc.ref, %specific_fn.loc95_42.1
// CHECK:STDOUT:   %var: ref %tuple.type.dab = var_storage invalid
// CHECK:STDOUT:   %.loc95_40.1: %MutableAndConstRange = acquire_value %mc.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.dab to %var = call %bound_method.loc95_42.2(%.loc95_40.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.c55 = impl_witness_access constants.%Iterate.impl_witness.091, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.174]
// CHECK:STDOUT:   %bound_method.loc95_42.3: <bound method> = bound_method %mc.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc95_42.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.8e9) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc95_42.4: <bound method> = bound_method %mc.ref, %specific_fn.loc95_42.2
// CHECK:STDOUT:   %.loc95_42.1: ref %Optional.b5c = temporary_storage
// CHECK:STDOUT:   %.loc95_40.2: %MutableAndConstRange = acquire_value %mc.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.b5c to %.loc95_42.1 = call %bound_method.loc95_42.4(%.loc95_40.2, %var)
// CHECK:STDOUT:   %.loc95_42.2: ref %Optional.b5c = temporary %.loc95_42.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc95_42.3: %Optional.HasValue.type.692 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.a86) [concrete = constants.%Optional.HasValue.46e]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.692 = name_ref HasValue, %.loc95_42.3 [concrete = constants.%Optional.HasValue.46e]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc95_42.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.a86) [concrete = constants.%Optional.HasValue.specific_fn.34b]
// CHECK:STDOUT:   %bound_method.loc95_42.5: <bound method> = bound_method %.loc95_42.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc95_42.4: %Optional.b5c = acquire_value %.loc95_42.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc95_42.5(%.loc95_42.4)
// CHECK:STDOUT:   %.loc95_42.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc95_42.6: bool = converted %Optional.HasValue.call, %.loc95_42.5
// CHECK:STDOUT:   if %.loc95_42.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc95_42.7: %Optional.Get.type.f3e = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.a86) [concrete = constants.%Optional.Get.480]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.f3e = name_ref Get, %.loc95_42.7 [concrete = constants.%Optional.Get.480]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc95_42.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.a86) [concrete = constants.%Optional.Get.specific_fn.621]
// CHECK:STDOUT:   %bound_method.loc95_42.6: <bound method> = bound_method %.loc95_42.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc95_42.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:   %.loc95_42.9: %Optional.b5c = acquire_value %.loc95_42.2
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
// CHECK:STDOUT:   %Destroy.facet.loc95_42.1: %Destroy.type = facet_value constants.%Optional.b5c, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:   %.loc95_42.12: %Destroy.type = converted constants.%Optional.b5c, %Destroy.facet.loc95_42.1 [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.2: %Destroy.type = facet_value constants.%Optional.b5c, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:   %.loc95_42.13: %Destroy.type = converted constants.%Optional.b5c, %Destroy.facet.loc95_42.2 [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc95_42.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc95_42.3: %Destroy.type = facet_value constants.%Optional.b5c, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:   %.loc95_42.14: %Destroy.type = converted constants.%Optional.b5c, %Destroy.facet.loc95_42.3 [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.4: %Destroy.type = facet_value constants.%Optional.b5c, (constants.%custom_witness.d60edf.7, constants.%custom_witness.07e1bc.7) [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:   %.loc95_42.15: %Destroy.type = converted constants.%Optional.b5c, %Destroy.facet.loc95_42.4 [concrete = constants.%Destroy.facet.9a3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc95_42.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc77_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc77_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc77_83.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.1fa
// CHECK:STDOUT:   %r.param_patt.loc77_81.2 => constants.%r.param_patt.82c
// CHECK:STDOUT:   %r.patt.loc77_81.2 => constants.%r.patt.c26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.f1d) {
// CHECK:STDOUT:   %R.patt.loc77_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc77_17.1 => constants.%facet_value.f1d
// CHECK:STDOUT:   %R.as_type.loc77_83.1 => constants.%MutableAndConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.fdb
// CHECK:STDOUT:   %r.param_patt.loc77_81.2 => constants.%r.param_patt.3a6
// CHECK:STDOUT:   %r.patt.loc77_81.2 => constants.%r.patt.403
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc77 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.091
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.310
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.bbe
// CHECK:STDOUT:   %.loc81_41.18 => constants.%.e19
// CHECK:STDOUT:   %impl.elem2.loc81_41.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.076
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.380
// CHECK:STDOUT:   %as_type => constants.%tuple.type.dab
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.2cb
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.ac7
// CHECK:STDOUT:   %.loc81_41.19 => constants.%.c55
// CHECK:STDOUT:   %impl.elem3.loc81_41.2 => constants.%T.as_type.as.Iterate.impl.Next.174
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.8b9
// CHECK:STDOUT: }
// CHECK:STDOUT:
