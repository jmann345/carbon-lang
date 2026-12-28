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
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.9c5: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.050: %T.as_type.as.OptionalStorage.impl.Get.type.9c5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.edf: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.063: %T.as_type.as.OptionalStorage.impl.Some.type.edf = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f6c: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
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
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f89: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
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
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.d60: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.f96: %T.as_type.as.Iterate.impl.Next.type.d60 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.2a5: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.c58: %T.as_type.as.Iterate.impl.NewCursor.type.2a5 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.14d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.d86: %Int.as.Copy.impl.Op.type.14d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.879: <witness> = impl_witness imports.%Copy.impl_witness_table.936, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.b62: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.1, %DestroyImpl.impl_witness.f89, %Copy.impl_witness.879) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.f75: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.b62> [concrete]
// CHECK:STDOUT:   %pattern_type.913: type = pattern_type %Iterate_where.type.f75 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.913 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.f75 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.5ad: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.9eb: %pattern_type.5ad = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.fcd: %pattern_type.5ad = wrapper_binding_pattern r, %r.param_patt.9eb [symbolic]
// CHECK:STDOUT:   %facet_type.15c: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.d4bbe0.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.d68: %facet_type.15c = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.fa0: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.d68) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.a12: %From.as_type.as.ImplicitAs.impl.Convert.type.fa0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.4ed: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.d7b: %Int.as.AnyInt.impl.AsInt.type.4ed = struct_value () [symbolic]
// CHECK:STDOUT:   %i.patt.dd2: %pattern_type.d94 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.a5c: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.d4f: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.a5c) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.3e2: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.d4f) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.8a9: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.d4f) [symbolic]
// CHECK:STDOUT:   %.011: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.3e2, %Iterate.facet.d4f [symbolic]
// CHECK:STDOUT:   %impl.elem2.9b8: %.011 = impl_witness_access %Iterate.lookup_impl_witness.a5c, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.8c7: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.a5c, element1 [symbolic]
// CHECK:STDOUT:   %as_type.ad7: type = facet_access_type %impl.elem1.8c7 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.28c: <specific function> = specific_impl_function %impl.elem2.9b8, @Iterate.WithSelf.NewCursor(%Iterate.facet.d4f) [symbolic]
// CHECK:STDOUT:   %.7ac: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.8a9, %Iterate.facet.d4f [symbolic]
// CHECK:STDOUT:   %impl.elem3.913: %.7ac = impl_witness_access %Iterate.lookup_impl_witness.a5c, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.de3: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.b62) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.162: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.608: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.180, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.b62) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.9c4: %Destroy.type = facet_value %DefaultOptionalStorage.de3, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.608) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.bfa: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.b62) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.7ee: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.bfa) [concrete]
// CHECK:STDOUT:   %Optional.47e: type = class_type @Optional, @Optional(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.c9c: <specific function> = specific_impl_function %impl.elem3.913, @Iterate.WithSelf.Next(%Iterate.facet.d4f) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.b52: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.de1: %Optional.HasValue.type.b52 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.ea2: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT:   %Optional.Get.0b9: %Optional.Get.type.ea2 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.6f1: <specific function> = specific_function %Optional.HasValue.de1, @Optional.HasValue(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.636: <specific function> = specific_function %Optional.Get.0b9, @Optional.Get(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.243: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.dd814b.1: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.4236a7.1: %Int.as.AddAssignWith.impl.Op.type.dd814b.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.dd814b.2: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.4236a7.2: %Int.as.AddAssignWith.impl.Op.type.dd814b.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.53e: type = facet_type <@IntFitsIn, @IntFitsIn(%i32) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.633: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i32) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.984: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.9f6: %facet_type.53e = facet_value %i32, (%custom_witness.633, %AnyInt.impl_witness.984) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.b4c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.d87, @From.as_type.as.ImplicitAs.impl(%int_32, %facet_value.9f6) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.641: %ImplicitAs.type.c90 = facet_value %i32, (%ImplicitAs.impl_witness.b4c) [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.fc9: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.487, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.641) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.c04: %AddAssignWith.type.243 = facet_value %i32, (%AddAssignWith.impl_witness.fc9) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.487: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.c04) [concrete]
// CHECK:STDOUT:   %.fcc: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.487, %AddAssignWith.facet.c04 [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.131b3d.1: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.641) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.50d3d3.1: %Int.as.AddAssignWith.impl.Op.type.131b3d.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.131b3d.2: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.641) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.50d3d3.2: %Int.as.AddAssignWith.impl.Op.type.131b3d.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.5511b7.1: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.50d3d3.2, @Int.as.AddAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet.641) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.5511b7.2: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.50d3d3.1, @Int.as.AddAssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.641) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc34 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8f8: %SubobjectDestroy.type = facet_value %Optional.47e, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.094: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8f8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.5df: %Destroy.type = facet_value %Optional.47e, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.094) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.07d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.38d) [concrete]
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
// CHECK:STDOUT:   %facet_value.283: %CppRange_where.type.4d3 = facet_value %MutableRange, (%custom_witness.d73, %DestroyImpl.impl_witness.07d, %custom_witness.d60edf.1, %DestroyImpl.impl_witness.f89, %Copy.impl_witness.879, %custom_witness.d73, %DestroyImpl.impl_witness.07d, %custom_witness.b95, %custom_witness.f56, %custom_witness.dbd, %custom_witness.c6a) [concrete]
// CHECK:STDOUT:   %tuple.type.b54: type = tuple_type (%Iterator.c86, %Iterator.c86) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.7bb: %SubobjectDestroy.type = facet_value %tuple.type.b54, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e24: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.7bb) [concrete]
// CHECK:STDOUT:   %Destroy.facet.9fd: %Destroy.type = facet_value %tuple.type.b54, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.e24) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.526: <witness> = impl_witness imports.%Iterate.impl_witness_table.162, @T.as_type.as.Iterate.impl(%facet_value.283) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.9e2: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.283) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.6d5: %T.as_type.as.Iterate.impl.NewCursor.type.9e2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.547: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.283) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.636: %T.as_type.as.Iterate.impl.Next.type.547 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.a66: %Iterate_where.type.f75 = facet_value %MutableRange, (%Iterate.impl_witness.526) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.359: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a26) [concrete]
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
// CHECK:STDOUT:   %facet_value.89e: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.aea, %DestroyImpl.impl_witness.359, %custom_witness.d60edf.1, %DestroyImpl.impl_witness.f89, %Copy.impl_witness.879, %custom_witness.aea, %DestroyImpl.impl_witness.359, %custom_witness.373, %custom_witness.b7a, %custom_witness.b01, %custom_witness.1cd) [concrete]
// CHECK:STDOUT:   %tuple.type.4be: type = tuple_type (%Iterator.0e9, %Iterator.0e9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.10 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3a4: %SubobjectDestroy.type = facet_value %tuple.type.4be, (%custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1ab: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.3a4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d0c: %Destroy.type = facet_value %tuple.type.4be, (%custom_witness.d60edf.11, %DestroyImpl.impl_witness.1ab) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.3fd: <witness> = impl_witness imports.%Iterate.impl_witness_table.162, @T.as_type.as.Iterate.impl(%facet_value.89e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.988: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.89e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.e21: %T.as_type.as.Iterate.impl.NewCursor.type.988 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.6c1: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.89e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.e35: %T.as_type.as.Iterate.impl.Next.type.6c1 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.024: %Iterate_where.type.f75 = facet_value %ConstRange, (%Iterate.impl_witness.3fd) [concrete]
// CHECK:STDOUT:   %r.param_patt.83e: %pattern_type.0ba = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.c21: %pattern_type.0ba = wrapper_binding_pattern r, %r.param_patt.83e [concrete]
// CHECK:STDOUT:   %Iterate.facet.129: %Iterate.type = facet_value %MutableRange, (%Iterate.impl_witness.526) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.9aa: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.129) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.46d: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.129) [concrete]
// CHECK:STDOUT:   %.9ac: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.9aa, %Iterate.facet.129 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.256: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.6d5, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.283) [concrete]
// CHECK:STDOUT:   %.af3: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.46d, %Iterate.facet.129 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.b93: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.636, @T.as_type.as.Iterate.impl.Next(%facet_value.283) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.805: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.9fd) [concrete]
// CHECK:STDOUT:   %Iterate.facet.db9: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.3fd) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.8c6: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.db9) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.2db: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.db9) [concrete]
// CHECK:STDOUT:   %.556: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.8c6, %Iterate.facet.db9 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.6b2: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.e21, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.89e) [concrete]
// CHECK:STDOUT:   %.a32: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.2db, %Iterate.facet.db9 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.75f: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.e35, @T.as_type.as.Iterate.impl.Next(%facet_value.89e) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.f8a: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.d0c) [concrete]
// CHECK:STDOUT:   %complete_type.26d: <witness> = complete_type_witness %tuple.type.b54 [concrete]
// CHECK:STDOUT:   %complete_type.933: <witness> = complete_type_witness %tuple.type.4be [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.45b: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f6c)]
// CHECK:STDOUT:   %Core.import_ref.578: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.edf) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.063)]
// CHECK:STDOUT:   %Core.import_ref.eb6b: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.ab9: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.9c5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.050)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.45b, %Core.import_ref.578, %Core.import_ref.eb6b, %Core.import_ref.ab9, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.14a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.14a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.d59: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.2a5) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.c58)]
// CHECK:STDOUT:   %Core.import_ref.ae3: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.d60) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.f96)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.162 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.d59, %Core.import_ref.ae3), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.14b2: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.14d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.d86)]
// CHECK:STDOUT:   %Copy.impl_witness_table.936 = impl_witness_table (%Core.import_ref.14b2), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.4c5e: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.fa0) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.a12)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.d87 = impl_witness_table (%Core.import_ref.4c5e), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N.fe9)]
// CHECK:STDOUT:   %Core.import_ref.777: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.4ed) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.d7b)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.777), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.992: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.162)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.180 = impl_witness_table (%Core.import_ref.992), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.482: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.2 (%Int.as.AddAssignWith.impl.Op.type.dd814b.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.2 (constants.%Int.as.AddAssignWith.impl.Op.4236a7.1)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.487 = impl_witness_table (%Core.import_ref.482), @Int.as.AddAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.Op.d33: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.1 (%Int.as.AddAssignWith.impl.Op.type.dd814b.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.1 (constants.%Int.as.AddAssignWith.impl.Op.4236a7.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc30_17.2: %Iterate_where.type.f75) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc30_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.a5c)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc30_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.d4f)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.3e2)]
// CHECK:STDOUT:   %.loc34_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc34_19.17 (constants.%.011)]
// CHECK:STDOUT:   %impl.elem2.loc34_19.2: @TestIterate.%.loc34_19.17 (%.011) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc34_19.2 (constants.%impl.elem2.9b8)]
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3: <specific function> = specific_impl_function %impl.elem2.loc34_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc34_19.3 (constants.%specific_impl_fn.28c)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.8a9)]
// CHECK:STDOUT:   %.loc34_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc34_19.18 (constants.%.7ac)]
// CHECK:STDOUT:   %impl.elem3.loc34_19.2: @TestIterate.%.loc34_19.18 (%.7ac) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc34_19.2 (constants.%impl.elem3.913)]
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4: <specific function> = specific_impl_function %impl.elem3.loc34_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc34_19.4 (constants.%specific_impl_fn.c9c)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc30_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.d94 = value_binding_pattern i [concrete = constants.%i.patt.dd2]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc30_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc34_19.1: @TestIterate.%.loc34_19.17 (%.011) = impl_witness_access constants.%Iterate.lookup_impl_witness.a5c, element2 [symbolic = %impl.elem2.loc34_19.2 (constants.%impl.elem2.9b8)]
// CHECK:STDOUT:     %bound_method.loc34_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc34_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc34_19.1: <specific function> = specific_impl_function %impl.elem2.loc34_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.d4f) [symbolic = %specific_impl_fn.loc34_19.3 (constants.%specific_impl_fn.28c)]
// CHECK:STDOUT:     %bound_method.loc34_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc34_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.ad7) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.ad7) to %var = call %bound_method.loc34_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc34_19.1: @TestIterate.%.loc34_19.18 (%.7ac) = impl_witness_access constants.%Iterate.lookup_impl_witness.a5c, element3 [symbolic = %impl.elem3.loc34_19.2 (constants.%impl.elem3.913)]
// CHECK:STDOUT:     %bound_method.loc34_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc34_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc34_19.2: <specific function> = specific_impl_function %impl.elem3.loc34_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.d4f) [symbolic = %specific_impl_fn.loc34_19.4 (constants.%specific_impl_fn.c9c)]
// CHECK:STDOUT:     %bound_method.loc34_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc34_19.2
// CHECK:STDOUT:     %.loc34_19.1: ref %Optional.47e = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.47e to %.loc34_19.1 = call %bound_method.loc34_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc34_19.2: ref %Optional.47e = temporary %.loc34_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc34_19.3: %Optional.HasValue.type.b52 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.HasValue.de1]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.b52 = name_ref HasValue, %.loc34_19.3 [concrete = constants.%Optional.HasValue.de1]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc34_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.HasValue.specific_fn.6f1]
// CHECK:STDOUT:     %bound_method.loc34_19.5: <bound method> = bound_method %.loc34_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc34_19.4: %Optional.47e = acquire_value %.loc34_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc34_19.5(%.loc34_19.4)
// CHECK:STDOUT:     %.loc34_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc34_19.6: bool = converted %Optional.HasValue.call, %.loc34_19.5
// CHECK:STDOUT:     if %.loc34_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc34_19.7: %Optional.Get.type.ea2 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.Get.0b9]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.ea2 = name_ref Get, %.loc34_19.7 [concrete = constants.%Optional.Get.0b9]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc34_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.Get.specific_fn.636]
// CHECK:STDOUT:     %bound_method.loc34_19.6: <bound method> = bound_method %.loc34_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc34_19.8: %Optional.47e = acquire_value %.loc34_19.2
// CHECK:STDOUT:     %Optional.Get.call: init %i32 = call %bound_method.loc34_19.6(%.loc34_19.8)
// CHECK:STDOUT:     %.loc34_19.9: %i32 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc34_19.10: %i32 = converted %Optional.Get.call, %.loc34_19.9
// CHECK:STDOUT:     %i32.loc34: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i: %i32 = wrapper_binding i, %.loc34_19.10
// CHECK:STDOUT:     %sum.ref: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %i32 = name_ref i, %i
// CHECK:STDOUT:     %impl.elem0.loc35: %.fcc = impl_witness_access constants.%AddAssignWith.impl_witness.fc9, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.50d3d3.2]
// CHECK:STDOUT:     %bound_method.loc35_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc35
// CHECK:STDOUT:     %specific_fn.loc35: <specific function> = specific_function %impl.elem0.loc35, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.641) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.5511b7.1]
// CHECK:STDOUT:     %bound_method.loc35_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc35
// CHECK:STDOUT:     %.loc35: %Int.as.AddAssignWith.impl.Op.type.131b3d.1 = specific_constant imports.%Core.Op.d33, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.641) [concrete = constants.%Int.as.AddAssignWith.impl.Op.50d3d3.1]
// CHECK:STDOUT:     %Op.ref: %Int.as.AddAssignWith.impl.Op.type.131b3d.1 = name_ref Op, %.loc35 [concrete = constants.%Int.as.AddAssignWith.impl.Op.50d3d3.1]
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.bound: <bound method> = bound_method %sum.ref, %Op.ref
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.641) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.5511b7.2]
// CHECK:STDOUT:     %bound_method.loc35_9.3: <bound method> = bound_method %sum.ref, %Int.as.AddAssignWith.impl.Op.specific_fn
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc35_9.3(%sum.ref, %i.ref)
// CHECK:STDOUT:     %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:     %.loc34_19.11: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:     %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:     %.loc34_19.12: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc34_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc34_19.3: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:     %.loc34_19.13: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc34_19.3 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:     %Destroy.facet.loc34_19.4: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:     %.loc34_19.14: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc34_19.4 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc34_19.2)
// CHECK:STDOUT:     %.loc34_19.15: %Destroy.type = converted constants.%as_type.ad7, constants.%impl.elem1.8c7 [symbolic = %impl.elem1 (constants.%impl.elem1.8c7)]
// CHECK:STDOUT:     %.loc34_19.16: %Destroy.type = converted constants.%as_type.ad7, constants.%impl.elem1.8c7 [symbolic = %impl.elem1 (constants.%impl.elem1.8c7)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34(%self.param: ref %Optional.47e) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc34_19.1: ref %DefaultOptionalStorage.de3 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.de3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.608) [concrete = constants.%Destroy.facet.9c4]
// CHECK:STDOUT:   %.loc34_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.de3, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.9c4]
// CHECK:STDOUT:   %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.de3, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.608) [concrete = constants.%Destroy.facet.9c4]
// CHECK:STDOUT:   %.loc34_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.de3, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.9c4]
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
// CHECK:STDOUT:   %impl.elem2.loc49: %.9ac = impl_witness_access constants.%Iterate.impl_witness.526, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.6d5]
// CHECK:STDOUT:   %bound_method.loc49_19.1: <bound method> = bound_method %m.ref, %impl.elem2.loc49
// CHECK:STDOUT:   %specific_fn.loc49_19.1: <specific function> = specific_function %impl.elem2.loc49, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.283) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.256]
// CHECK:STDOUT:   %bound_method.loc49_19.2: <bound method> = bound_method %m.ref, %specific_fn.loc49_19.1
// CHECK:STDOUT:   %var.loc49: ref %tuple.type.b54 = var_storage invalid
// CHECK:STDOUT:   %.loc49_18.1: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc49: init %tuple.type.b54 to %var.loc49 = call %bound_method.loc49_19.2(%.loc49_18.1)
// CHECK:STDOUT:   assign %var.loc49, %T.as_type.as.Iterate.impl.NewCursor.call.loc49
// CHECK:STDOUT:   br !for.next.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc49:
// CHECK:STDOUT:   %impl.elem3.loc49: %.af3 = impl_witness_access constants.%Iterate.impl_witness.526, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.636]
// CHECK:STDOUT:   %bound_method.loc49_19.3: <bound method> = bound_method %m.ref, %impl.elem3.loc49
// CHECK:STDOUT:   %specific_fn.loc49_19.2: <specific function> = specific_function %impl.elem3.loc49, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.283) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.b93]
// CHECK:STDOUT:   %bound_method.loc49_19.4: <bound method> = bound_method %m.ref, %specific_fn.loc49_19.2
// CHECK:STDOUT:   %.loc49_19.1: ref %Optional.47e = temporary_storage
// CHECK:STDOUT:   %.loc49_18.2: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc49: init %Optional.47e to %.loc49_19.1 = call %bound_method.loc49_19.4(%.loc49_18.2, %var.loc49)
// CHECK:STDOUT:   %.loc49_19.2: ref %Optional.47e = temporary %.loc49_19.1, %T.as_type.as.Iterate.impl.Next.call.loc49
// CHECK:STDOUT:   %.loc49_19.3: %Optional.HasValue.type.b52 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.HasValue.de1]
// CHECK:STDOUT:   %HasValue.ref.loc49: %Optional.HasValue.type.b52 = name_ref HasValue, %.loc49_19.3 [concrete = constants.%Optional.HasValue.de1]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc49: <bound method> = bound_method %.loc49_19.2, %HasValue.ref.loc49
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc49: <specific function> = specific_function %HasValue.ref.loc49, @Optional.HasValue(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.HasValue.specific_fn.6f1]
// CHECK:STDOUT:   %bound_method.loc49_19.5: <bound method> = bound_method %.loc49_19.2, %Optional.HasValue.specific_fn.loc49
// CHECK:STDOUT:   %.loc49_19.4: %Optional.47e = acquire_value %.loc49_19.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc49: init bool = call %bound_method.loc49_19.5(%.loc49_19.4)
// CHECK:STDOUT:   %.loc49_19.5: bool = value_of_initializer %Optional.HasValue.call.loc49
// CHECK:STDOUT:   %.loc49_19.6: bool = converted %Optional.HasValue.call.loc49, %.loc49_19.5
// CHECK:STDOUT:   if %.loc49_19.6 br !for.body.loc49 else br !for.done.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc49:
// CHECK:STDOUT:   %.loc49_19.7: %Optional.Get.type.ea2 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.Get.0b9]
// CHECK:STDOUT:   %Get.ref.loc49: %Optional.Get.type.ea2 = name_ref Get, %.loc49_19.7 [concrete = constants.%Optional.Get.0b9]
// CHECK:STDOUT:   %Optional.Get.bound.loc49: <bound method> = bound_method %.loc49_19.2, %Get.ref.loc49
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc49: <specific function> = specific_function %Get.ref.loc49, @Optional.Get(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.Get.specific_fn.636]
// CHECK:STDOUT:   %bound_method.loc49_19.6: <bound method> = bound_method %.loc49_19.2, %Optional.Get.specific_fn.loc49
// CHECK:STDOUT:   %.loc49_19.8: %Optional.47e = acquire_value %.loc49_19.2
// CHECK:STDOUT:   %Optional.Get.call.loc49: init %i32 = call %bound_method.loc49_19.6(%.loc49_19.8)
// CHECK:STDOUT:   %.loc49_19.9: %i32 = value_of_initializer %Optional.Get.call.loc49
// CHECK:STDOUT:   %.loc49_19.10: %i32 = converted %Optional.Get.call.loc49, %.loc49_19.9
// CHECK:STDOUT:   %i32.loc49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i.loc49: %i32 = wrapper_binding i, %.loc49_19.10
// CHECK:STDOUT:   %sum.ref.loc50: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref.loc50: %i32 = name_ref i, %i.loc49
// CHECK:STDOUT:   %impl.elem0.loc50: %.fcc = impl_witness_access constants.%AddAssignWith.impl_witness.fc9, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.50d3d3.2]
// CHECK:STDOUT:   %bound_method.loc50_9.1: <bound method> = bound_method %sum.ref.loc50, %impl.elem0.loc50
// CHECK:STDOUT:   %specific_fn.loc50: <specific function> = specific_function %impl.elem0.loc50, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.641) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.5511b7.1]
// CHECK:STDOUT:   %bound_method.loc50_9.2: <bound method> = bound_method %sum.ref.loc50, %specific_fn.loc50
// CHECK:STDOUT:   %.loc50: %Int.as.AddAssignWith.impl.Op.type.131b3d.1 = specific_constant imports.%Core.Op.d33, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.641) [concrete = constants.%Int.as.AddAssignWith.impl.Op.50d3d3.1]
// CHECK:STDOUT:   %Op.ref.loc50: %Int.as.AddAssignWith.impl.Op.type.131b3d.1 = name_ref Op, %.loc50 [concrete = constants.%Int.as.AddAssignWith.impl.Op.50d3d3.1]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.bound.loc50: <bound method> = bound_method %sum.ref.loc50, %Op.ref.loc50
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.loc50: <specific function> = specific_function %Op.ref.loc50, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.641) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.5511b7.2]
// CHECK:STDOUT:   %bound_method.loc50_9.3: <bound method> = bound_method %sum.ref.loc50, %Int.as.AddAssignWith.impl.Op.specific_fn.loc50
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call.loc50: init %empty_tuple.type = call %bound_method.loc50_9.3(%sum.ref.loc50, %i.ref.loc50)
// CHECK:STDOUT:   %Destroy.facet.loc49_19.1: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %.loc49_19.11: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc49_19.1 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.2: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %.loc49_19.12: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc49_19.2 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc49_19.2)
// CHECK:STDOUT:   br !for.next.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc49:
// CHECK:STDOUT:   %Destroy.facet.loc49_19.3: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %.loc49_19.13: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc49_19.3 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.4: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %.loc49_19.14: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc49_19.4 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc49_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc49_19.5: %Destroy.type = facet_value constants.%tuple.type.b54, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e24) [concrete = constants.%Destroy.facet.9fd]
// CHECK:STDOUT:   %.loc49_19.15: %Destroy.type = converted constants.%tuple.type.b54, %Destroy.facet.loc49_19.5 [concrete = constants.%Destroy.facet.9fd]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.6: %Destroy.type = facet_value constants.%tuple.type.b54, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.e24) [concrete = constants.%Destroy.facet.9fd]
// CHECK:STDOUT:   %.loc49_19.16: %Destroy.type = converted constants.%tuple.type.b54, %Destroy.facet.loc49_19.6 [concrete = constants.%Destroy.facet.9fd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var.loc49)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc55: %pattern_type.d94 = value_binding_pattern i [concrete = constants.%i.patt.dd2]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %ConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2.loc55: %.556 = impl_witness_access constants.%Iterate.impl_witness.3fd, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.e21]
// CHECK:STDOUT:   %bound_method.loc55_19.1: <bound method> = bound_method %c.ref, %impl.elem2.loc55
// CHECK:STDOUT:   %specific_fn.loc55_19.1: <specific function> = specific_function %impl.elem2.loc55, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.89e) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.6b2]
// CHECK:STDOUT:   %bound_method.loc55_19.2: <bound method> = bound_method %c.ref, %specific_fn.loc55_19.1
// CHECK:STDOUT:   %var.loc55: ref %tuple.type.4be = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc55: init %tuple.type.4be to %var.loc55 = call %bound_method.loc55_19.2(%c.ref)
// CHECK:STDOUT:   assign %var.loc55, %T.as_type.as.Iterate.impl.NewCursor.call.loc55
// CHECK:STDOUT:   br !for.next.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc55:
// CHECK:STDOUT:   %impl.elem3.loc55: %.a32 = impl_witness_access constants.%Iterate.impl_witness.3fd, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.e35]
// CHECK:STDOUT:   %bound_method.loc55_19.3: <bound method> = bound_method %c.ref, %impl.elem3.loc55
// CHECK:STDOUT:   %specific_fn.loc55_19.2: <specific function> = specific_function %impl.elem3.loc55, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.89e) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.75f]
// CHECK:STDOUT:   %bound_method.loc55_19.4: <bound method> = bound_method %c.ref, %specific_fn.loc55_19.2
// CHECK:STDOUT:   %.loc55_19.1: ref %Optional.47e = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc55: init %Optional.47e to %.loc55_19.1 = call %bound_method.loc55_19.4(%c.ref, %var.loc55)
// CHECK:STDOUT:   %.loc55_19.2: ref %Optional.47e = temporary %.loc55_19.1, %T.as_type.as.Iterate.impl.Next.call.loc55
// CHECK:STDOUT:   %.loc55_19.3: %Optional.HasValue.type.b52 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.HasValue.de1]
// CHECK:STDOUT:   %HasValue.ref.loc55: %Optional.HasValue.type.b52 = name_ref HasValue, %.loc55_19.3 [concrete = constants.%Optional.HasValue.de1]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc55: <bound method> = bound_method %.loc55_19.2, %HasValue.ref.loc55
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc55: <specific function> = specific_function %HasValue.ref.loc55, @Optional.HasValue(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.HasValue.specific_fn.6f1]
// CHECK:STDOUT:   %bound_method.loc55_19.5: <bound method> = bound_method %.loc55_19.2, %Optional.HasValue.specific_fn.loc55
// CHECK:STDOUT:   %.loc55_19.4: %Optional.47e = acquire_value %.loc55_19.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc55: init bool = call %bound_method.loc55_19.5(%.loc55_19.4)
// CHECK:STDOUT:   %.loc55_19.5: bool = value_of_initializer %Optional.HasValue.call.loc55
// CHECK:STDOUT:   %.loc55_19.6: bool = converted %Optional.HasValue.call.loc55, %.loc55_19.5
// CHECK:STDOUT:   if %.loc55_19.6 br !for.body.loc55 else br !for.done.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc55:
// CHECK:STDOUT:   %.loc55_19.7: %Optional.Get.type.ea2 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.Get.0b9]
// CHECK:STDOUT:   %Get.ref.loc55: %Optional.Get.type.ea2 = name_ref Get, %.loc55_19.7 [concrete = constants.%Optional.Get.0b9]
// CHECK:STDOUT:   %Optional.Get.bound.loc55: <bound method> = bound_method %.loc55_19.2, %Get.ref.loc55
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc55: <specific function> = specific_function %Get.ref.loc55, @Optional.Get(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.Get.specific_fn.636]
// CHECK:STDOUT:   %bound_method.loc55_19.6: <bound method> = bound_method %.loc55_19.2, %Optional.Get.specific_fn.loc55
// CHECK:STDOUT:   %.loc55_19.8: %Optional.47e = acquire_value %.loc55_19.2
// CHECK:STDOUT:   %Optional.Get.call.loc55: init %i32 = call %bound_method.loc55_19.6(%.loc55_19.8)
// CHECK:STDOUT:   %.loc55_19.9: %i32 = value_of_initializer %Optional.Get.call.loc55
// CHECK:STDOUT:   %.loc55_19.10: %i32 = converted %Optional.Get.call.loc55, %.loc55_19.9
// CHECK:STDOUT:   %i32.loc55: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i.loc55: %i32 = wrapper_binding i, %.loc55_19.10
// CHECK:STDOUT:   %sum.ref.loc56: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref.loc56: %i32 = name_ref i, %i.loc55
// CHECK:STDOUT:   %impl.elem0.loc56: %.fcc = impl_witness_access constants.%AddAssignWith.impl_witness.fc9, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.50d3d3.2]
// CHECK:STDOUT:   %bound_method.loc56_9.1: <bound method> = bound_method %sum.ref.loc56, %impl.elem0.loc56
// CHECK:STDOUT:   %specific_fn.loc56: <specific function> = specific_function %impl.elem0.loc56, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.641) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.5511b7.1]
// CHECK:STDOUT:   %bound_method.loc56_9.2: <bound method> = bound_method %sum.ref.loc56, %specific_fn.loc56
// CHECK:STDOUT:   %.loc56: %Int.as.AddAssignWith.impl.Op.type.131b3d.1 = specific_constant imports.%Core.Op.d33, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.641) [concrete = constants.%Int.as.AddAssignWith.impl.Op.50d3d3.1]
// CHECK:STDOUT:   %Op.ref.loc56: %Int.as.AddAssignWith.impl.Op.type.131b3d.1 = name_ref Op, %.loc56 [concrete = constants.%Int.as.AddAssignWith.impl.Op.50d3d3.1]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.bound.loc56: <bound method> = bound_method %sum.ref.loc56, %Op.ref.loc56
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.loc56: <specific function> = specific_function %Op.ref.loc56, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.641) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.5511b7.2]
// CHECK:STDOUT:   %bound_method.loc56_9.3: <bound method> = bound_method %sum.ref.loc56, %Int.as.AddAssignWith.impl.Op.specific_fn.loc56
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call.loc56: init %empty_tuple.type = call %bound_method.loc56_9.3(%sum.ref.loc56, %i.ref.loc56)
// CHECK:STDOUT:   %Destroy.facet.loc55_19.1: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %.loc55_19.11: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc55_19.1 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.2: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %.loc55_19.12: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc55_19.2 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc55_19.2)
// CHECK:STDOUT:   br !for.next.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc55:
// CHECK:STDOUT:   %Destroy.facet.loc55_19.3: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %.loc55_19.13: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc55_19.3 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.4: %Destroy.type = facet_value constants.%Optional.47e, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.094) [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   %.loc55_19.14: %Destroy.type = converted constants.%Optional.47e, %Destroy.facet.loc55_19.4 [concrete = constants.%Destroy.facet.5df]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc55_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc55_19.5: %Destroy.type = facet_value constants.%tuple.type.4be, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.1ab) [concrete = constants.%Destroy.facet.d0c]
// CHECK:STDOUT:   %.loc55_19.15: %Destroy.type = converted constants.%tuple.type.4be, %Destroy.facet.loc55_19.5 [concrete = constants.%Destroy.facet.d0c]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.6: %Destroy.type = facet_value constants.%tuple.type.4be, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.1ab) [concrete = constants.%Destroy.facet.d0c]
// CHECK:STDOUT:   %.loc55_19.16: %Destroy.type = converted constants.%tuple.type.4be, %Destroy.facet.loc55_19.6 [concrete = constants.%Destroy.facet.d0c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%var.loc55)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.5ad
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.9eb
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.fcd
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.a66) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%facet_value.a66
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%MutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e63
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.c79
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.94f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc30 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.526
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.129
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.9aa
// CHECK:STDOUT:   %.loc34_19.17 => constants.%.9ac
// CHECK:STDOUT:   %impl.elem2.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.6d5
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.256
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.9fd
// CHECK:STDOUT:   %as_type => constants.%tuple.type.b54
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.26d
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.46d
// CHECK:STDOUT:   %.loc34_19.18 => constants.%.af3
// CHECK:STDOUT:   %impl.elem3.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.Next.636
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.b93
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.805
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.024) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%facet_value.024
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.0ba
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.83e
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.c21
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc30 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.3fd
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.db9
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.8c6
// CHECK:STDOUT:   %.loc34_19.17 => constants.%.556
// CHECK:STDOUT:   %impl.elem2.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.e21
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.6b2
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.d0c
// CHECK:STDOUT:   %as_type => constants.%tuple.type.4be
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.933
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.2db
// CHECK:STDOUT:   %.loc34_19.18 => constants.%.a32
// CHECK:STDOUT:   %impl.elem3.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.Next.e35
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.75f
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.f8a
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
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.9c5: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.050: %T.as_type.as.OptionalStorage.impl.Get.type.9c5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.edf: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.063: %T.as_type.as.OptionalStorage.impl.Some.type.edf = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f6c: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.d60: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.f96: %T.as_type.as.Iterate.impl.Next.type.d60 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.2a5: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.c58: %T.as_type.as.Iterate.impl.NewCursor.type.2a5 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.09e) [concrete]
// CHECK:STDOUT:   %const.879: type = const_type %DiffValueType [concrete]
// CHECK:STDOUT:   %ptr.816: type = ptr_type %const.879 [concrete]
// CHECK:STDOUT:   %ptr.cd0: type = ptr_type %DiffValueType [concrete]
// CHECK:STDOUT:   %DiffValueType.Op.type.6b3357.2: type = fn_type @DiffValueType.Op.2 [concrete]
// CHECK:STDOUT:   %DiffValueType.Op.c06794.2: %DiffValueType.Op.type.6b3357.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3a1: <witness> = custom_witness (%DiffValueType.Op.c06794.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.39c: %facet_type.130 = facet_value %DiffValueType, (%custom_witness.5df, %DestroyImpl.impl_witness.dc7, %custom_witness.3a1) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.730: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.39c> [concrete]
// CHECK:STDOUT:   %pattern_type.b56: type = pattern_type %Iterate_where.type.730 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.b56 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.730 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.35d: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.patt.d0e: %pattern_type.35d = ref_binding_pattern r [symbolic]
// CHECK:STDOUT:   %r.param_patt.d07: %pattern_type.35d = var_param_pattern %r.patt.d0e [symbolic]
// CHECK:STDOUT:   %i.patt.ec6: %pattern_type.149 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.226: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.609: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.226) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.085: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.609) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.891: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.609) [symbolic]
// CHECK:STDOUT:   %.bcf87: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.085, %Iterate.facet.609 [symbolic]
// CHECK:STDOUT:   %impl.elem2.a1f: %.bcf87 = impl_witness_access %Iterate.lookup_impl_witness.226, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.807: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.226, element1 [symbolic]
// CHECK:STDOUT:   %as_type.d55: type = facet_access_type %impl.elem1.807 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.2ac: <specific function> = specific_impl_function %impl.elem2.a1f, @Iterate.WithSelf.NewCursor(%Iterate.facet.609) [symbolic]
// CHECK:STDOUT:   %.69e: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.891, %Iterate.facet.609 [symbolic]
// CHECK:STDOUT:   %impl.elem3.f74: %.69e = impl_witness_access %Iterate.lookup_impl_witness.226, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.2e4: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.39c) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.162: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c57: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.180, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.39c) [concrete]
// CHECK:STDOUT:   %Destroy.facet.b64: %Destroy.type = facet_value %DiffValueType, (%custom_witness.5df, %DestroyImpl.impl_witness.dc7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.a7b: %Destroy.type = facet_value %DefaultOptionalStorage.2e4, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.c57) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.2ef: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.39c) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.c40: %OptionalStorage.type = facet_value %DiffValueType, (%OptionalStorage.impl_witness.2ef) [concrete]
// CHECK:STDOUT:   %Optional.050: type = class_type @Optional, @Optional(%OptionalStorage.facet.c40) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.f43: <specific function> = specific_impl_function %impl.elem3.f74, @Iterate.WithSelf.Next(%Iterate.facet.609) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.e33: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.c40) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.be6: %Optional.HasValue.type.e33 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.5ee: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.c40) [concrete]
// CHECK:STDOUT:   %Optional.Get.44d: %Optional.Get.type.5ee = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.b81: <specific function> = specific_function %Optional.HasValue.be6, @Optional.HasValue(%OptionalStorage.facet.c40) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.927: <specific function> = specific_function %Optional.Get.44d, @Optional.Get(%OptionalStorage.facet.c40) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc44 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.183: %SubobjectDestroy.type = facet_value %Optional.050, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c0d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.183) [concrete]
// CHECK:STDOUT:   %Destroy.facet.5b4: %Destroy.type = facet_value %Optional.050, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.c0d) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.72b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.2c5) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.1: %Iterator.Op.type.52fc60.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ef9: <witness> = custom_witness (%DiffValueType, %Iterator.Op.8264f7.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.2: %Iterator.Op.type.52fc60.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3e8: <witness> = custom_witness (%Iterator.Op.8264f7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8f8: %SubobjectDestroy.type = facet_value %Iterator.8c4, (%custom_witness.3e8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.bbd: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8f8) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.3: %Iterator.Op.type.52fc60.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5d8: <witness> = custom_witness (%Iterator.Op.8264f7.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.1: type = fn_type @Equal.1 [concrete]
// CHECK:STDOUT:   %Equal.285b15.1: %Equal.type.ca8475.1 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.1: type = fn_type @NotEqual.1 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.1: %NotEqual.type.53d9ee.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d609: <witness> = custom_witness (%Equal.285b15.1, %NotEqual.119263.1), @EqWith, @EqWith(%Sentinel.10f) [concrete]
// CHECK:STDOUT:   %facet_value.683: %CppRange_where.type.4d3 = facet_value %DiffMutableRange, (%custom_witness.a00, %DestroyImpl.impl_witness.72b, %custom_witness.5df, %DestroyImpl.impl_witness.dc7, %custom_witness.3a1, %custom_witness.3e8, %DestroyImpl.impl_witness.bbd, %custom_witness.ef9, %custom_witness.5d8, %custom_witness.d609, %custom_witness.17c) [concrete]
// CHECK:STDOUT:   %tuple.type.ae9: type = tuple_type (%Iterator.8c4, %Sentinel.10f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.935: %SubobjectDestroy.type = facet_value %tuple.type.ae9, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6a0: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.935) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e21: %Destroy.type = facet_value %tuple.type.ae9, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.6a0) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.f9b: <witness> = impl_witness imports.%Iterate.impl_witness_table.162, @T.as_type.as.Iterate.impl(%facet_value.683) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.9a3: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.683) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.606: %T.as_type.as.Iterate.impl.NewCursor.type.9a3 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.9b4: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.683) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.c53: %T.as_type.as.Iterate.impl.Next.type.9b4 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.46e: %Iterate_where.type.730 = facet_value %DiffMutableRange, (%Iterate.impl_witness.f9b) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0a6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6f9) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.1: type = fn_type @Iterator.Op.4 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.1: %Iterator.Op.type.b35306.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bb2: <witness> = custom_witness (%DiffValueType, %Iterator.Op.97003a.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.2: type = fn_type @Iterator.Op.5 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.2: %Iterator.Op.type.b35306.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ff8: <witness> = custom_witness (%Iterator.Op.97003a.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.ad2: %SubobjectDestroy.type = facet_value %Iterator.7ad, (%custom_witness.ff8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1b1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.ad2) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.3: type = fn_type @Iterator.Op.6 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.3: %Iterator.Op.type.b35306.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0ca: <witness> = custom_witness (%Iterator.Op.97003a.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.2: type = fn_type @Equal.2 [concrete]
// CHECK:STDOUT:   %Equal.285b15.2: %Equal.type.ca8475.2 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.2: type = fn_type @NotEqual.2 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.2: %NotEqual.type.53d9ee.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5a2: <witness> = custom_witness (%Equal.285b15.2, %NotEqual.119263.2), @EqWith, @EqWith(%Sentinel.f0f) [concrete]
// CHECK:STDOUT:   %facet_value.b63: %CppRange_where.type.4d3 = facet_value %DiffConstRange, (%custom_witness.30c, %DestroyImpl.impl_witness.0a6, %custom_witness.5df, %DestroyImpl.impl_witness.dc7, %custom_witness.3a1, %custom_witness.ff8, %DestroyImpl.impl_witness.1b1, %custom_witness.bb2, %custom_witness.0ca, %custom_witness.5a2, %custom_witness.c1b) [concrete]
// CHECK:STDOUT:   %tuple.type.198: type = tuple_type (%Iterator.7ad, %Sentinel.f0f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.10 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.c8f: %SubobjectDestroy.type = facet_value %tuple.type.198, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b27: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.c8f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.cc8: %Destroy.type = facet_value %tuple.type.198, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.b27) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.7e8: <witness> = impl_witness imports.%Iterate.impl_witness_table.162, @T.as_type.as.Iterate.impl(%facet_value.b63) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.0ed: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.b63) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.c0e: %T.as_type.as.Iterate.impl.NewCursor.type.0ed = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.f8d: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.b63) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.f75: %T.as_type.as.Iterate.impl.Next.type.f8d = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.70a: %Iterate_where.type.730 = facet_value %DiffConstRange, (%Iterate.impl_witness.7e8) [concrete]
// CHECK:STDOUT:   %r.patt.9c0: %pattern_type.7dd = ref_binding_pattern r [concrete]
// CHECK:STDOUT:   %r.param_patt.992: %pattern_type.7dd = var_param_pattern %r.patt.9c0 [concrete]
// CHECK:STDOUT:   %Iterate.facet.405: %Iterate.type = facet_value %DiffMutableRange, (%Iterate.impl_witness.f9b) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.70e: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.405) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.e81: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.405) [concrete]
// CHECK:STDOUT:   %.8c5: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.70e, %Iterate.facet.405 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.332: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.606, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.683) [concrete]
// CHECK:STDOUT:   %.382f: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.e81, %Iterate.facet.405 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.d87: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.c53, @T.as_type.as.Iterate.impl.Next(%facet_value.683) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.a75: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.e21) [concrete]
// CHECK:STDOUT:   %Iterate.facet.0da: %Iterate.type = facet_value %DiffConstRange, (%Iterate.impl_witness.7e8) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.c10: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.0da) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.138: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.0da) [concrete]
// CHECK:STDOUT:   %.f1e: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.c10, %Iterate.facet.0da [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.19c: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.c0e, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.b63) [concrete]
// CHECK:STDOUT:   %.881: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.138, %Iterate.facet.0da [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.409: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.f75, @T.as_type.as.Iterate.impl.Next(%facet_value.b63) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.7d2: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.cc8) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.45b: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f6c)]
// CHECK:STDOUT:   %Core.import_ref.578: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.edf) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.063)]
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.ab9: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.9c5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.050)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.45b, %Core.import_ref.578, %Core.import_ref.eb6, %Core.import_ref.ab9, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.14a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.14a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.d59: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.2a5) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.c58)]
// CHECK:STDOUT:   %Core.import_ref.ae3: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.d60) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.f96)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.162 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.d59, %Core.import_ref.ae3), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %DiffValueType.decl: type = class_decl @DiffValueType [concrete = constants.%DiffValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.992: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.162)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.180 = impl_witness_table (%Core.import_ref.992), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DiffMutableRange.decl: type = class_decl @DiffMutableRange [concrete = constants.%DiffMutableRange] {} {}
// CHECK:STDOUT:   %DiffConstRange.decl: type = class_decl @DiffConstRange [concrete = constants.%DiffConstRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc40_17.2: %Iterate_where.type.730) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc40_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.226)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc40_79.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.609)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.085)]
// CHECK:STDOUT:   %.loc44_33.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc44_33.20 (constants.%.bcf87)]
// CHECK:STDOUT:   %impl.elem2.loc44_33.2: @TestIterate.%.loc44_33.20 (%.bcf87) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc44_33.2 (constants.%impl.elem2.a1f)]
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3: <specific function> = specific_impl_function %impl.elem2.loc44_33.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc44_33.3 (constants.%specific_impl_fn.2ac)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.891)]
// CHECK:STDOUT:   %.loc44_33.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc44_33.21 (constants.%.69e)]
// CHECK:STDOUT:   %impl.elem3.loc44_33.2: @TestIterate.%.loc44_33.21 (%.69e) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc44_33.2 (constants.%impl.elem3.f74)]
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4: <specific function> = specific_impl_function %impl.elem3.loc44_33.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc44_33.4 (constants.%specific_impl_fn.f43)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: ref @TestIterate.%R.as_type.loc40_79.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.149 = value_binding_pattern i [concrete = constants.%i.patt.ec6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: ref @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc44_33.1: @TestIterate.%.loc44_33.20 (%.bcf87) = impl_witness_access constants.%Iterate.lookup_impl_witness.226, element2 [symbolic = %impl.elem2.loc44_33.2 (constants.%impl.elem2.a1f)]
// CHECK:STDOUT:     %bound_method.loc44_33.1: <bound method> = bound_method %r.ref, %impl.elem2.loc44_33.1
// CHECK:STDOUT:     %specific_impl_fn.loc44_33.1: <specific function> = specific_impl_function %impl.elem2.loc44_33.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.609) [symbolic = %specific_impl_fn.loc44_33.3 (constants.%specific_impl_fn.2ac)]
// CHECK:STDOUT:     %bound_method.loc44_33.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc44_33.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.d55) = var_storage invalid
// CHECK:STDOUT:     %.loc44_32.1: @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.d55) to %var = call %bound_method.loc44_33.2(%.loc44_32.1)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc44_33.1: @TestIterate.%.loc44_33.21 (%.69e) = impl_witness_access constants.%Iterate.lookup_impl_witness.226, element3 [symbolic = %impl.elem3.loc44_33.2 (constants.%impl.elem3.f74)]
// CHECK:STDOUT:     %bound_method.loc44_33.3: <bound method> = bound_method %r.ref, %impl.elem3.loc44_33.1
// CHECK:STDOUT:     %specific_impl_fn.loc44_33.2: <specific function> = specific_impl_function %impl.elem3.loc44_33.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.609) [symbolic = %specific_impl_fn.loc44_33.4 (constants.%specific_impl_fn.f43)]
// CHECK:STDOUT:     %bound_method.loc44_33.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc44_33.2
// CHECK:STDOUT:     %.loc44_33.1: ref %Optional.050 = temporary_storage
// CHECK:STDOUT:     %.loc44_32.2: @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.050 to %.loc44_33.1 = call %bound_method.loc44_33.4(%.loc44_32.2, %var)
// CHECK:STDOUT:     %.loc44_33.2: ref %Optional.050 = temporary %.loc44_33.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc44_33.3: %Optional.HasValue.type.e33 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.HasValue.be6]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.e33 = name_ref HasValue, %.loc44_33.3 [concrete = constants.%Optional.HasValue.be6]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc44_33.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.HasValue.specific_fn.b81]
// CHECK:STDOUT:     %bound_method.loc44_33.5: <bound method> = bound_method %.loc44_33.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc44_33.4: %Optional.050 = acquire_value %.loc44_33.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc44_33.5(%.loc44_33.4)
// CHECK:STDOUT:     %.loc44_33.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc44_33.6: bool = converted %Optional.HasValue.call, %.loc44_33.5
// CHECK:STDOUT:     if %.loc44_33.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc44_33.7: %Optional.Get.type.5ee = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.Get.44d]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.5ee = name_ref Get, %.loc44_33.7 [concrete = constants.%Optional.Get.44d]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc44_33.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.Get.specific_fn.927]
// CHECK:STDOUT:     %bound_method.loc44_33.6: <bound method> = bound_method %.loc44_33.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc44_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:     %.loc44_33.9: %Optional.050 = acquire_value %.loc44_33.2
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
// CHECK:STDOUT:     %Destroy.facet.loc44_33.1: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dc7) [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:     %.loc44_33.12: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc44_33.1 [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.2: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dc7) [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:     %.loc44_33.13: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc44_33.2 [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc44_33.10)
// CHECK:STDOUT:     %Destroy.facet.loc44_33.3: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:     %.loc44_33.14: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc44_33.3 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.4: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:     %.loc44_33.15: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc44_33.4 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc44_33.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc44_33.5: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:     %.loc44_33.16: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc44_33.5 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.6: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:     %.loc44_33.17: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc44_33.6 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc44_33.2)
// CHECK:STDOUT:     %.loc44_33.18: %Destroy.type = converted constants.%as_type.d55, constants.%impl.elem1.807 [symbolic = %impl.elem1 (constants.%impl.elem1.807)]
// CHECK:STDOUT:     %.loc44_33.19: %Destroy.type = converted constants.%as_type.d55, constants.%impl.elem1.807 [symbolic = %impl.elem1 (constants.%impl.elem1.807)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc44(%self.param: ref %Optional.050) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc44_33.1: ref %DefaultOptionalStorage.2e4 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc44_33.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.2e4, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.c57) [concrete = constants.%Destroy.facet.a7b]
// CHECK:STDOUT:   %.loc44_33.2: %Destroy.type = converted constants.%DefaultOptionalStorage.2e4, %Destroy.facet.loc44_33.1 [concrete = constants.%Destroy.facet.a7b]
// CHECK:STDOUT:   %Destroy.facet.loc44_33.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.2e4, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.c57) [concrete = constants.%Destroy.facet.a7b]
// CHECK:STDOUT:   %.loc44_33.3: %Destroy.type = converted constants.%DefaultOptionalStorage.2e4, %Destroy.facet.loc44_33.2 [concrete = constants.%Destroy.facet.a7b]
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
// CHECK:STDOUT:   %impl.elem2.loc59: %.8c5 = impl_witness_access constants.%Iterate.impl_witness.f9b, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.606]
// CHECK:STDOUT:   %bound_method.loc59_33.1: <bound method> = bound_method %m.ref, %impl.elem2.loc59
// CHECK:STDOUT:   %specific_fn.loc59_33.1: <specific function> = specific_function %impl.elem2.loc59, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.683) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.332]
// CHECK:STDOUT:   %bound_method.loc59_33.2: <bound method> = bound_method %m.ref, %specific_fn.loc59_33.1
// CHECK:STDOUT:   %var.loc59: ref %tuple.type.ae9 = var_storage invalid
// CHECK:STDOUT:   %.loc59_32.1: %DiffMutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc59: init %tuple.type.ae9 to %var.loc59 = call %bound_method.loc59_33.2(%.loc59_32.1)
// CHECK:STDOUT:   assign %var.loc59, %T.as_type.as.Iterate.impl.NewCursor.call.loc59
// CHECK:STDOUT:   br !for.next.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc59:
// CHECK:STDOUT:   %impl.elem3.loc59: %.382f = impl_witness_access constants.%Iterate.impl_witness.f9b, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.c53]
// CHECK:STDOUT:   %bound_method.loc59_33.3: <bound method> = bound_method %m.ref, %impl.elem3.loc59
// CHECK:STDOUT:   %specific_fn.loc59_33.2: <specific function> = specific_function %impl.elem3.loc59, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.683) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.d87]
// CHECK:STDOUT:   %bound_method.loc59_33.4: <bound method> = bound_method %m.ref, %specific_fn.loc59_33.2
// CHECK:STDOUT:   %.loc59_33.1: ref %Optional.050 = temporary_storage
// CHECK:STDOUT:   %.loc59_32.2: %DiffMutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc59: init %Optional.050 to %.loc59_33.1 = call %bound_method.loc59_33.4(%.loc59_32.2, %var.loc59)
// CHECK:STDOUT:   %.loc59_33.2: ref %Optional.050 = temporary %.loc59_33.1, %T.as_type.as.Iterate.impl.Next.call.loc59
// CHECK:STDOUT:   %.loc59_33.3: %Optional.HasValue.type.e33 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.HasValue.be6]
// CHECK:STDOUT:   %HasValue.ref.loc59: %Optional.HasValue.type.e33 = name_ref HasValue, %.loc59_33.3 [concrete = constants.%Optional.HasValue.be6]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc59: <bound method> = bound_method %.loc59_33.2, %HasValue.ref.loc59
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc59: <specific function> = specific_function %HasValue.ref.loc59, @Optional.HasValue(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.HasValue.specific_fn.b81]
// CHECK:STDOUT:   %bound_method.loc59_33.5: <bound method> = bound_method %.loc59_33.2, %Optional.HasValue.specific_fn.loc59
// CHECK:STDOUT:   %.loc59_33.4: %Optional.050 = acquire_value %.loc59_33.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc59: init bool = call %bound_method.loc59_33.5(%.loc59_33.4)
// CHECK:STDOUT:   %.loc59_33.5: bool = value_of_initializer %Optional.HasValue.call.loc59
// CHECK:STDOUT:   %.loc59_33.6: bool = converted %Optional.HasValue.call.loc59, %.loc59_33.5
// CHECK:STDOUT:   if %.loc59_33.6 br !for.body.loc59 else br !for.done.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc59:
// CHECK:STDOUT:   %.loc59_33.7: %Optional.Get.type.5ee = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.Get.44d]
// CHECK:STDOUT:   %Get.ref.loc59: %Optional.Get.type.5ee = name_ref Get, %.loc59_33.7 [concrete = constants.%Optional.Get.44d]
// CHECK:STDOUT:   %Optional.Get.bound.loc59: <bound method> = bound_method %.loc59_33.2, %Get.ref.loc59
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc59: <specific function> = specific_function %Get.ref.loc59, @Optional.Get(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.Get.specific_fn.927]
// CHECK:STDOUT:   %bound_method.loc59_33.6: <bound method> = bound_method %.loc59_33.2, %Optional.Get.specific_fn.loc59
// CHECK:STDOUT:   %.loc59_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:   %.loc59_33.9: %Optional.050 = acquire_value %.loc59_33.2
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
// CHECK:STDOUT:   %Destroy.facet.loc59_33.1: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dc7) [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:   %.loc59_33.12: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc59_33.1 [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.2: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dc7) [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:   %.loc59_33.13: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc59_33.2 [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc59_33.10)
// CHECK:STDOUT:   %Destroy.facet.loc59_33.3: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %.loc59_33.14: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc59_33.3 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.4: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %.loc59_33.15: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc59_33.4 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc59_33.2)
// CHECK:STDOUT:   br !for.next.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc59:
// CHECK:STDOUT:   %Destroy.facet.loc59_33.5: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %.loc59_33.16: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc59_33.5 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.6: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %.loc59_33.17: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc59_33.6 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc59_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_33.7: %Destroy.type = facet_value constants.%tuple.type.ae9, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.6a0) [concrete = constants.%Destroy.facet.e21]
// CHECK:STDOUT:   %.loc59_33.18: %Destroy.type = converted constants.%tuple.type.ae9, %Destroy.facet.loc59_33.7 [concrete = constants.%Destroy.facet.e21]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.8: %Destroy.type = facet_value constants.%tuple.type.ae9, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.6a0) [concrete = constants.%Destroy.facet.e21]
// CHECK:STDOUT:   %.loc59_33.19: %Destroy.type = converted constants.%tuple.type.ae9, %Destroy.facet.loc59_33.8 [concrete = constants.%Destroy.facet.e21]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var.loc59)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc63: %pattern_type.149 = value_binding_pattern i [concrete = constants.%i.patt.ec6]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %DiffConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2.loc63: %.f1e = impl_witness_access constants.%Iterate.impl_witness.7e8, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.c0e]
// CHECK:STDOUT:   %bound_method.loc63_33.1: <bound method> = bound_method %c.ref, %impl.elem2.loc63
// CHECK:STDOUT:   %specific_fn.loc63_33.1: <specific function> = specific_function %impl.elem2.loc63, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.b63) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.19c]
// CHECK:STDOUT:   %bound_method.loc63_33.2: <bound method> = bound_method %c.ref, %specific_fn.loc63_33.1
// CHECK:STDOUT:   %var.loc63: ref %tuple.type.198 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc63: init %tuple.type.198 to %var.loc63 = call %bound_method.loc63_33.2(%c.ref)
// CHECK:STDOUT:   assign %var.loc63, %T.as_type.as.Iterate.impl.NewCursor.call.loc63
// CHECK:STDOUT:   br !for.next.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc63:
// CHECK:STDOUT:   %impl.elem3.loc63: %.881 = impl_witness_access constants.%Iterate.impl_witness.7e8, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.f75]
// CHECK:STDOUT:   %bound_method.loc63_33.3: <bound method> = bound_method %c.ref, %impl.elem3.loc63
// CHECK:STDOUT:   %specific_fn.loc63_33.2: <specific function> = specific_function %impl.elem3.loc63, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.b63) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.409]
// CHECK:STDOUT:   %bound_method.loc63_33.4: <bound method> = bound_method %c.ref, %specific_fn.loc63_33.2
// CHECK:STDOUT:   %.loc63_33.1: ref %Optional.050 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc63: init %Optional.050 to %.loc63_33.1 = call %bound_method.loc63_33.4(%c.ref, %var.loc63)
// CHECK:STDOUT:   %.loc63_33.2: ref %Optional.050 = temporary %.loc63_33.1, %T.as_type.as.Iterate.impl.Next.call.loc63
// CHECK:STDOUT:   %.loc63_33.3: %Optional.HasValue.type.e33 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.HasValue.be6]
// CHECK:STDOUT:   %HasValue.ref.loc63: %Optional.HasValue.type.e33 = name_ref HasValue, %.loc63_33.3 [concrete = constants.%Optional.HasValue.be6]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc63: <bound method> = bound_method %.loc63_33.2, %HasValue.ref.loc63
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc63: <specific function> = specific_function %HasValue.ref.loc63, @Optional.HasValue(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.HasValue.specific_fn.b81]
// CHECK:STDOUT:   %bound_method.loc63_33.5: <bound method> = bound_method %.loc63_33.2, %Optional.HasValue.specific_fn.loc63
// CHECK:STDOUT:   %.loc63_33.4: %Optional.050 = acquire_value %.loc63_33.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc63: init bool = call %bound_method.loc63_33.5(%.loc63_33.4)
// CHECK:STDOUT:   %.loc63_33.5: bool = value_of_initializer %Optional.HasValue.call.loc63
// CHECK:STDOUT:   %.loc63_33.6: bool = converted %Optional.HasValue.call.loc63, %.loc63_33.5
// CHECK:STDOUT:   if %.loc63_33.6 br !for.body.loc63 else br !for.done.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc63:
// CHECK:STDOUT:   %.loc63_33.7: %Optional.Get.type.5ee = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.Get.44d]
// CHECK:STDOUT:   %Get.ref.loc63: %Optional.Get.type.5ee = name_ref Get, %.loc63_33.7 [concrete = constants.%Optional.Get.44d]
// CHECK:STDOUT:   %Optional.Get.bound.loc63: <bound method> = bound_method %.loc63_33.2, %Get.ref.loc63
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc63: <specific function> = specific_function %Get.ref.loc63, @Optional.Get(constants.%OptionalStorage.facet.c40) [concrete = constants.%Optional.Get.specific_fn.927]
// CHECK:STDOUT:   %bound_method.loc63_33.6: <bound method> = bound_method %.loc63_33.2, %Optional.Get.specific_fn.loc63
// CHECK:STDOUT:   %.loc63_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:   %.loc63_33.9: %Optional.050 = acquire_value %.loc63_33.2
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
// CHECK:STDOUT:   %Destroy.facet.loc63_33.1: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dc7) [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:   %.loc63_33.12: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc63_33.1 [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.2: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dc7) [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:   %.loc63_33.13: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc63_33.2 [concrete = constants.%Destroy.facet.b64]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc63_33.10)
// CHECK:STDOUT:   %Destroy.facet.loc63_33.3: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %.loc63_33.14: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc63_33.3 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.4: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %.loc63_33.15: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc63_33.4 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%.loc63_33.2)
// CHECK:STDOUT:   br !for.next.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc63:
// CHECK:STDOUT:   %Destroy.facet.loc63_33.5: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %.loc63_33.16: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc63_33.5 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.6: %Destroy.type = facet_value constants.%Optional.050, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.c0d) [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   %.loc63_33.17: %Destroy.type = converted constants.%Optional.050, %Destroy.facet.loc63_33.6 [concrete = constants.%Destroy.facet.5b4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc63_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc63_33.7: %Destroy.type = facet_value constants.%tuple.type.198, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.b27) [concrete = constants.%Destroy.facet.cc8]
// CHECK:STDOUT:   %.loc63_33.18: %Destroy.type = converted constants.%tuple.type.198, %Destroy.facet.loc63_33.7 [concrete = constants.%Destroy.facet.cc8]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.8: %Destroy.type = facet_value constants.%tuple.type.198, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.b27) [concrete = constants.%Destroy.facet.cc8]
// CHECK:STDOUT:   %.loc63_33.19: %Destroy.type = converted constants.%tuple.type.198, %Destroy.facet.loc63_33.8 [concrete = constants.%Destroy.facet.cc8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%var.loc63)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.35d
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.d0e
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.d07
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.46e) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%facet_value.46e
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%DiffMutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.611
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.5fe
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.a4b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc40 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.f9b
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.405
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.70e
// CHECK:STDOUT:   %.loc44_33.20 => constants.%.8c5
// CHECK:STDOUT:   %impl.elem2.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.606
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.332
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.e21
// CHECK:STDOUT:   %as_type => constants.%tuple.type.ae9
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.34d
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.e81
// CHECK:STDOUT:   %.loc44_33.21 => constants.%.382f
// CHECK:STDOUT:   %impl.elem3.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.Next.c53
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.d87
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.a75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.70a) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%facet_value.70a
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%DiffConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.7dd
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.9c0
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.992
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc40 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.7e8
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.0da
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.c10
// CHECK:STDOUT:   %.loc44_33.20 => constants.%.f1e
// CHECK:STDOUT:   %impl.elem2.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.c0e
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.19c
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.cc8
// CHECK:STDOUT:   %as_type => constants.%tuple.type.198
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.6be
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.138
// CHECK:STDOUT:   %.loc44_33.21 => constants.%.881
// CHECK:STDOUT:   %impl.elem3.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.Next.f75
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.409
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.7d2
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
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.9c5: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.050: %T.as_type.as.OptionalStorage.impl.Get.type.9c5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.edf: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.063: %T.as_type.as.OptionalStorage.impl.Some.type.edf = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f6c: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.d60: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.f96: %T.as_type.as.Iterate.impl.Next.type.d60 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.2a5: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.c58: %T.as_type.as.Iterate.impl.NewCursor.type.2a5 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.37e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d8b) [concrete]
// CHECK:STDOUT:   %OverloadValueType.Op.type.1d5244.2: type = fn_type @OverloadValueType.Op.2 [concrete]
// CHECK:STDOUT:   %OverloadValueType.Op.8c031c.2: %OverloadValueType.Op.type.1d5244.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.619: <witness> = custom_witness (%OverloadValueType.Op.8c031c.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.684: %facet_type.130 = facet_value %OverloadValueType, (%custom_witness.0ab, %DestroyImpl.impl_witness.37e, %custom_witness.619) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.dd9: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.684> [concrete]
// CHECK:STDOUT:   %pattern_type.554: type = pattern_type %Iterate_where.type.dd9 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.554 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.dd9 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.e26: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.patt.50c: %pattern_type.e26 = ref_binding_pattern r [symbolic]
// CHECK:STDOUT:   %r.param_patt.085: %pattern_type.e26 = var_param_pattern %r.patt.50c [symbolic]
// CHECK:STDOUT:   %_.patt.a10: %pattern_type.804 = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.96d: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.c6b: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.96d) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.593: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.c6b) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.b91: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.c6b) [symbolic]
// CHECK:STDOUT:   %.ff4: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.593, %Iterate.facet.c6b [symbolic]
// CHECK:STDOUT:   %impl.elem2.c88: %.ff4 = impl_witness_access %Iterate.lookup_impl_witness.96d, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.e0c: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.96d, element1 [symbolic]
// CHECK:STDOUT:   %as_type.bab: type = facet_access_type %impl.elem1.e0c [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.95b: <specific function> = specific_impl_function %impl.elem2.c88, @Iterate.WithSelf.NewCursor(%Iterate.facet.c6b) [symbolic]
// CHECK:STDOUT:   %.831: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.b91, %Iterate.facet.c6b [symbolic]
// CHECK:STDOUT:   %impl.elem3.7da: %.831 = impl_witness_access %Iterate.lookup_impl_witness.96d, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6ad: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.684) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.162: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f97: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.180, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.684) [concrete]
// CHECK:STDOUT:   %Destroy.facet.69b: %Destroy.type = facet_value %OverloadValueType, (%custom_witness.0ab, %DestroyImpl.impl_witness.37e) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.e28: %Destroy.type = facet_value %DefaultOptionalStorage.6ad, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.f97) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.ff9: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.684) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.20c: %OptionalStorage.type = facet_value %OverloadValueType, (%OptionalStorage.impl_witness.ff9) [concrete]
// CHECK:STDOUT:   %Optional.913: type = class_type @Optional, @Optional(%OptionalStorage.facet.20c) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.83f: <specific function> = specific_impl_function %impl.elem3.7da, @Iterate.WithSelf.Next(%Iterate.facet.c6b) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.5ef: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.20c) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.22f: %Optional.HasValue.type.5ef = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.bae: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.20c) [concrete]
// CHECK:STDOUT:   %Optional.Get.106: %Optional.Get.type.bae = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.9f4: <specific function> = specific_function %Optional.HasValue.22f, @Optional.HasValue(%OptionalStorage.facet.20c) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.09f: <specific function> = specific_function %Optional.Get.106, @Optional.Get(%OptionalStorage.facet.20c) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc27 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.657: %SubobjectDestroy.type = facet_value %Optional.913, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1b1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.657) [concrete]
// CHECK:STDOUT:   %Destroy.facet.03a: %Destroy.type = facet_value %Optional.913, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.1b1) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.36c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e6d) [concrete]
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
// CHECK:STDOUT:   %facet_value.389: %CppRange_where.type.4d3 = facet_value %Range, (%custom_witness.a60, %DestroyImpl.impl_witness.36c, %custom_witness.0ab, %DestroyImpl.impl_witness.37e, %custom_witness.619, %custom_witness.a60, %DestroyImpl.impl_witness.36c, %custom_witness.708, %custom_witness.fd1, %custom_witness.a1e, %custom_witness.afd) [concrete]
// CHECK:STDOUT:   %tuple.type.e958: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.772: %SubobjectDestroy.type = facet_value %tuple.type.e958, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.723: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.772) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d0f: %Destroy.type = facet_value %tuple.type.e958, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.723) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.0ad: <witness> = impl_witness imports.%Iterate.impl_witness_table.162, @T.as_type.as.Iterate.impl(%facet_value.389) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.cf0: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.389) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.186: %T.as_type.as.Iterate.impl.NewCursor.type.cf0 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.f47: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.389) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.950: %T.as_type.as.Iterate.impl.Next.type.f47 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.c67: %Iterate_where.type.dd9 = facet_value %Range, (%Iterate.impl_witness.0ad) [concrete]
// CHECK:STDOUT:   %r.patt.b9f: %pattern_type.23f = ref_binding_pattern r [concrete]
// CHECK:STDOUT:   %r.param_patt.466: %pattern_type.23f = var_param_pattern %r.patt.b9f [concrete]
// CHECK:STDOUT:   %Iterate.facet.ced: %Iterate.type = facet_value %Range, (%Iterate.impl_witness.0ad) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.f18: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.ced) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.1e9: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.ced) [concrete]
// CHECK:STDOUT:   %.69a: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.f18, %Iterate.facet.ced [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.186, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.389) [concrete]
// CHECK:STDOUT:   %.798: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.1e9, %Iterate.facet.ced [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.950, @T.as_type.as.Iterate.impl.Next(%facet_value.389) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.29b: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.d0f) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.45b: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f6c)]
// CHECK:STDOUT:   %Core.import_ref.578: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.edf) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.063)]
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.ab9: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.9c5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.050)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.45b, %Core.import_ref.578, %Core.import_ref.eb6, %Core.import_ref.ab9, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.14a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.14a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.d59: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.2a5) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.c58)]
// CHECK:STDOUT:   %Core.import_ref.ae3: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.d60) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.f96)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.162 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.d59, %Core.import_ref.ae3), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %OverloadValueType.decl: type = class_decl @OverloadValueType [concrete = constants.%OverloadValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.992: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.162)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.180 = impl_witness_table (%Core.import_ref.992), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Range.decl: type = class_decl @Range [concrete = constants.%Range] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc25_17.2: %Iterate_where.type.dd9) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc25_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.96d)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc25_83.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.c6b)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.593)]
// CHECK:STDOUT:   %.loc27_37.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc27_37.20 (constants.%.ff4)]
// CHECK:STDOUT:   %impl.elem2.loc27_37.2: @TestIterate.%.loc27_37.20 (%.ff4) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc27_37.2 (constants.%impl.elem2.c88)]
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.3: <specific function> = specific_impl_function %impl.elem2.loc27_37.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc27_37.3 (constants.%specific_impl_fn.95b)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.b91)]
// CHECK:STDOUT:   %.loc27_37.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc27_37.21 (constants.%.831)]
// CHECK:STDOUT:   %impl.elem3.loc27_37.2: @TestIterate.%.loc27_37.21 (%.831) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc27_37.2 (constants.%impl.elem3.7da)]
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.4: <specific function> = specific_impl_function %impl.elem3.loc27_37.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc27_37.4 (constants.%specific_impl_fn.83f)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: ref @TestIterate.%R.as_type.loc25_83.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %_.patt: %pattern_type.804 = value_binding_pattern _ [concrete = constants.%_.patt.a10]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: ref @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc27_37.1: @TestIterate.%.loc27_37.20 (%.ff4) = impl_witness_access constants.%Iterate.lookup_impl_witness.96d, element2 [symbolic = %impl.elem2.loc27_37.2 (constants.%impl.elem2.c88)]
// CHECK:STDOUT:     %bound_method.loc27_37.1: <bound method> = bound_method %r.ref, %impl.elem2.loc27_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc27_37.1: <specific function> = specific_impl_function %impl.elem2.loc27_37.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.c6b) [symbolic = %specific_impl_fn.loc27_37.3 (constants.%specific_impl_fn.95b)]
// CHECK:STDOUT:     %bound_method.loc27_37.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc27_37.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.bab) = var_storage invalid
// CHECK:STDOUT:     %.loc27_36.1: @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.bab) to %var = call %bound_method.loc27_37.2(%.loc27_36.1)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc27_37.1: @TestIterate.%.loc27_37.21 (%.831) = impl_witness_access constants.%Iterate.lookup_impl_witness.96d, element3 [symbolic = %impl.elem3.loc27_37.2 (constants.%impl.elem3.7da)]
// CHECK:STDOUT:     %bound_method.loc27_37.3: <bound method> = bound_method %r.ref, %impl.elem3.loc27_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc27_37.2: <specific function> = specific_impl_function %impl.elem3.loc27_37.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.c6b) [symbolic = %specific_impl_fn.loc27_37.4 (constants.%specific_impl_fn.83f)]
// CHECK:STDOUT:     %bound_method.loc27_37.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc27_37.2
// CHECK:STDOUT:     %.loc27_37.1: ref %Optional.913 = temporary_storage
// CHECK:STDOUT:     %.loc27_36.2: @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.913 to %.loc27_37.1 = call %bound_method.loc27_37.4(%.loc27_36.2, %var)
// CHECK:STDOUT:     %.loc27_37.2: ref %Optional.913 = temporary %.loc27_37.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc27_37.3: %Optional.HasValue.type.5ef = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.20c) [concrete = constants.%Optional.HasValue.22f]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.5ef = name_ref HasValue, %.loc27_37.3 [concrete = constants.%Optional.HasValue.22f]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc27_37.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.20c) [concrete = constants.%Optional.HasValue.specific_fn.9f4]
// CHECK:STDOUT:     %bound_method.loc27_37.5: <bound method> = bound_method %.loc27_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc27_37.4: %Optional.913 = acquire_value %.loc27_37.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc27_37.5(%.loc27_37.4)
// CHECK:STDOUT:     %.loc27_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc27_37.6: bool = converted %Optional.HasValue.call, %.loc27_37.5
// CHECK:STDOUT:     if %.loc27_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc27_37.7: %Optional.Get.type.bae = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.20c) [concrete = constants.%Optional.Get.106]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.bae = name_ref Get, %.loc27_37.7 [concrete = constants.%Optional.Get.106]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc27_37.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.20c) [concrete = constants.%Optional.Get.specific_fn.09f]
// CHECK:STDOUT:     %bound_method.loc27_37.6: <bound method> = bound_method %.loc27_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc27_37.8: ref %OverloadValueType = temporary_storage
// CHECK:STDOUT:     %.loc27_37.9: %Optional.913 = acquire_value %.loc27_37.2
// CHECK:STDOUT:     %Optional.Get.call: init %OverloadValueType to %.loc27_37.8 = call %bound_method.loc27_37.6(%.loc27_37.9)
// CHECK:STDOUT:     %.loc27_37.10: ref %OverloadValueType = temporary %.loc27_37.8, %Optional.Get.call
// CHECK:STDOUT:     %.loc27_37.11: %OverloadValueType = acquire_value %.loc27_37.10
// CHECK:STDOUT:     %.loc27_14: type = splice_block %OverloadValueType.ref.loc27 [concrete = constants.%OverloadValueType] {
// CHECK:STDOUT:       %Cpp.ref.loc27: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %OverloadValueType.ref.loc27: type = name_ref OverloadValueType, imports.%OverloadValueType.decl [concrete = constants.%OverloadValueType]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %_: %OverloadValueType = wrapper_binding _, %.loc27_37.11
// CHECK:STDOUT:     %Destroy.facet.loc27_37.1: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.37e) [concrete = constants.%Destroy.facet.69b]
// CHECK:STDOUT:     %.loc27_37.12: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc27_37.1 [concrete = constants.%Destroy.facet.69b]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.2: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.37e) [concrete = constants.%Destroy.facet.69b]
// CHECK:STDOUT:     %.loc27_37.13: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc27_37.2 [concrete = constants.%Destroy.facet.69b]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc27_37.10)
// CHECK:STDOUT:     %Destroy.facet.loc27_37.3: %Destroy.type = facet_value constants.%Optional.913, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.1b1) [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:     %.loc27_37.14: %Destroy.type = converted constants.%Optional.913, %Destroy.facet.loc27_37.3 [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.4: %Destroy.type = facet_value constants.%Optional.913, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.1b1) [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:     %.loc27_37.15: %Destroy.type = converted constants.%Optional.913, %Destroy.facet.loc27_37.4 [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc27_37.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc27_37.5: %Destroy.type = facet_value constants.%Optional.913, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.1b1) [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:     %.loc27_37.16: %Destroy.type = converted constants.%Optional.913, %Destroy.facet.loc27_37.5 [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.6: %Destroy.type = facet_value constants.%Optional.913, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.1b1) [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:     %.loc27_37.17: %Destroy.type = converted constants.%Optional.913, %Destroy.facet.loc27_37.6 [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc27_37.2)
// CHECK:STDOUT:     %.loc27_37.18: %Destroy.type = converted constants.%as_type.bab, constants.%impl.elem1.e0c [symbolic = %impl.elem1 (constants.%impl.elem1.e0c)]
// CHECK:STDOUT:     %.loc27_37.19: %Destroy.type = converted constants.%as_type.bab, constants.%impl.elem1.e0c [symbolic = %impl.elem1 (constants.%impl.elem1.e0c)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27(%self.param: ref %Optional.913) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc27_37.1: ref %DefaultOptionalStorage.6ad = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc27_37.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.6ad, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.f97) [concrete = constants.%Destroy.facet.e28]
// CHECK:STDOUT:   %.loc27_37.2: %Destroy.type = converted constants.%DefaultOptionalStorage.6ad, %Destroy.facet.loc27_37.1 [concrete = constants.%Destroy.facet.e28]
// CHECK:STDOUT:   %Destroy.facet.loc27_37.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.6ad, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.f97) [concrete = constants.%Destroy.facet.e28]
// CHECK:STDOUT:   %.loc27_37.3: %Destroy.type = converted constants.%DefaultOptionalStorage.6ad, %Destroy.facet.loc27_37.2 [concrete = constants.%Destroy.facet.e28]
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
// CHECK:STDOUT:   %impl.elem2: %.69a = impl_witness_access constants.%Iterate.impl_witness.0ad, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.186]
// CHECK:STDOUT:   %bound_method.loc37_37.1: <bound method> = bound_method %r.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc37_37.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.389) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc37_37.2: <bound method> = bound_method %r.ref, %specific_fn.loc37_37.1
// CHECK:STDOUT:   %var: ref %tuple.type.e958 = var_storage invalid
// CHECK:STDOUT:   %.loc37_36.1: %Range = acquire_value %r.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.e958 to %var = call %bound_method.loc37_37.2(%.loc37_36.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.798 = impl_witness_access constants.%Iterate.impl_witness.0ad, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.950]
// CHECK:STDOUT:   %bound_method.loc37_37.3: <bound method> = bound_method %r.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc37_37.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.389) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc37_37.4: <bound method> = bound_method %r.ref, %specific_fn.loc37_37.2
// CHECK:STDOUT:   %.loc37_37.1: ref %Optional.913 = temporary_storage
// CHECK:STDOUT:   %.loc37_36.2: %Range = acquire_value %r.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.913 to %.loc37_37.1 = call %bound_method.loc37_37.4(%.loc37_36.2, %var)
// CHECK:STDOUT:   %.loc37_37.2: ref %Optional.913 = temporary %.loc37_37.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc37_37.3: %Optional.HasValue.type.5ef = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.20c) [concrete = constants.%Optional.HasValue.22f]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.5ef = name_ref HasValue, %.loc37_37.3 [concrete = constants.%Optional.HasValue.22f]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc37_37.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.20c) [concrete = constants.%Optional.HasValue.specific_fn.9f4]
// CHECK:STDOUT:   %bound_method.loc37_37.5: <bound method> = bound_method %.loc37_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc37_37.4: %Optional.913 = acquire_value %.loc37_37.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc37_37.5(%.loc37_37.4)
// CHECK:STDOUT:   %.loc37_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc37_37.6: bool = converted %Optional.HasValue.call, %.loc37_37.5
// CHECK:STDOUT:   if %.loc37_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc37_37.7: %Optional.Get.type.bae = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.20c) [concrete = constants.%Optional.Get.106]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.bae = name_ref Get, %.loc37_37.7 [concrete = constants.%Optional.Get.106]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc37_37.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.20c) [concrete = constants.%Optional.Get.specific_fn.09f]
// CHECK:STDOUT:   %bound_method.loc37_37.6: <bound method> = bound_method %.loc37_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc37_37.8: ref %OverloadValueType = temporary_storage
// CHECK:STDOUT:   %.loc37_37.9: %Optional.913 = acquire_value %.loc37_37.2
// CHECK:STDOUT:   %Optional.Get.call: init %OverloadValueType to %.loc37_37.8 = call %bound_method.loc37_37.6(%.loc37_37.9)
// CHECK:STDOUT:   %.loc37_37.10: ref %OverloadValueType = temporary %.loc37_37.8, %Optional.Get.call
// CHECK:STDOUT:   %.loc37_37.11: %OverloadValueType = acquire_value %.loc37_37.10
// CHECK:STDOUT:   %.loc37_14: type = splice_block %OverloadValueType.ref [concrete = constants.%OverloadValueType] {
// CHECK:STDOUT:     %Cpp.ref.loc37: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %OverloadValueType.ref: type = name_ref OverloadValueType, imports.%OverloadValueType.decl [concrete = constants.%OverloadValueType]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_: %OverloadValueType = wrapper_binding _, %.loc37_37.11
// CHECK:STDOUT:   %Destroy.facet.loc37_37.1: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.37e) [concrete = constants.%Destroy.facet.69b]
// CHECK:STDOUT:   %.loc37_37.12: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc37_37.1 [concrete = constants.%Destroy.facet.69b]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.2: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.37e) [concrete = constants.%Destroy.facet.69b]
// CHECK:STDOUT:   %.loc37_37.13: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc37_37.2 [concrete = constants.%Destroy.facet.69b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc37_37.10)
// CHECK:STDOUT:   %Destroy.facet.loc37_37.3: %Destroy.type = facet_value constants.%Optional.913, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.1b1) [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:   %.loc37_37.14: %Destroy.type = converted constants.%Optional.913, %Destroy.facet.loc37_37.3 [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.4: %Destroy.type = facet_value constants.%Optional.913, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.1b1) [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:   %.loc37_37.15: %Destroy.type = converted constants.%Optional.913, %Destroy.facet.loc37_37.4 [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc37_37.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc37_37.5: %Destroy.type = facet_value constants.%Optional.913, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.1b1) [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:   %.loc37_37.16: %Destroy.type = converted constants.%Optional.913, %Destroy.facet.loc37_37.5 [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.6: %Destroy.type = facet_value constants.%Optional.913, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.1b1) [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:   %.loc37_37.17: %Destroy.type = converted constants.%Optional.913, %Destroy.facet.loc37_37.6 [concrete = constants.%Destroy.facet.03a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc37_37.2)
// CHECK:STDOUT:   %Destroy.facet.loc37_37.7: %Destroy.type = facet_value constants.%tuple.type.e958, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.723) [concrete = constants.%Destroy.facet.d0f]
// CHECK:STDOUT:   %.loc37_37.18: %Destroy.type = converted constants.%tuple.type.e958, %Destroy.facet.loc37_37.7 [concrete = constants.%Destroy.facet.d0f]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.8: %Destroy.type = facet_value constants.%tuple.type.e958, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.723) [concrete = constants.%Destroy.facet.d0f]
// CHECK:STDOUT:   %.loc37_37.19: %Destroy.type = converted constants.%tuple.type.e958, %Destroy.facet.loc37_37.8 [concrete = constants.%Destroy.facet.d0f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc25_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc25_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc25_83.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e26
// CHECK:STDOUT:   %r.patt.loc25_81.2 => constants.%r.patt.50c
// CHECK:STDOUT:   %r.param_patt.loc25_76.2 => constants.%r.param_patt.085
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.c67) {
// CHECK:STDOUT:   %R.patt.loc25_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc25_17.1 => constants.%facet_value.c67
// CHECK:STDOUT:   %R.as_type.loc25_83.1 => constants.%Range
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.23f
// CHECK:STDOUT:   %r.patt.loc25_81.2 => constants.%r.patt.b9f
// CHECK:STDOUT:   %r.param_patt.loc25_76.2 => constants.%r.param_patt.466
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc25 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.0ad
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.ced
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.f18
// CHECK:STDOUT:   %.loc27_37.20 => constants.%.69a
// CHECK:STDOUT:   %impl.elem2.loc27_37.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.186
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.d0f
// CHECK:STDOUT:   %as_type => constants.%tuple.type.e958
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.b2f
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.1e9
// CHECK:STDOUT:   %.loc27_37.21 => constants.%.798
// CHECK:STDOUT:   %impl.elem3.loc27_37.2 => constants.%T.as_type.as.Iterate.impl.Next.950
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.5 => constants.%SelfDestruct.specific_fn.29b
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
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.9c5: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.050: %T.as_type.as.OptionalStorage.impl.Get.type.9c5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.edf: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.063: %T.as_type.as.OptionalStorage.impl.Some.type.edf = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f6c: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.d60: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.f96: %T.as_type.as.Iterate.impl.Next.type.d60 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.2a5: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.c58: %T.as_type.as.Iterate.impl.NewCursor.type.2a5 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.29b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f67) [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.type.7b6: type = fn_type @Float.as.Copy.impl.Op, @Float.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.e16: %Float.as.Copy.impl.Op.type.7b6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.f88: <witness> = impl_witness imports.%Copy.impl_witness_table.b5a, @Float.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.48c: %facet_type.130 = facet_value %f64.761, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.29b, %Copy.impl_witness.f88) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.2ec: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.48c> [concrete]
// CHECK:STDOUT:   %pattern_type.5b8: type = pattern_type %Iterate_where.type.2ec [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.5b8 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.2ec = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.e2c: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.296: %pattern_type.e2c = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.4d5: %pattern_type.e2c = wrapper_binding_pattern r, %r.param_patt.296 [symbolic]
// CHECK:STDOUT:   %i.patt.f52: %pattern_type.667 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.38c: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.1ec: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.38c) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.ea5: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.1ec) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.d7a: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.1ec) [symbolic]
// CHECK:STDOUT:   %.49b: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.ea5, %Iterate.facet.1ec [symbolic]
// CHECK:STDOUT:   %impl.elem2.c56: %.49b = impl_witness_access %Iterate.lookup_impl_witness.38c, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.030: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.38c, element1 [symbolic]
// CHECK:STDOUT:   %as_type.33f: type = facet_access_type %impl.elem1.030 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.54c: <specific function> = specific_impl_function %impl.elem2.c56, @Iterate.WithSelf.NewCursor(%Iterate.facet.1ec) [symbolic]
// CHECK:STDOUT:   %.b80: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.d7a, %Iterate.facet.1ec [symbolic]
// CHECK:STDOUT:   %impl.elem3.f34: %.b80 = impl_witness_access %Iterate.lookup_impl_witness.38c, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.0bc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.48c) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.162: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0b3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.180, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.48c) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.2b5: %Destroy.type = facet_value %DefaultOptionalStorage.0bc, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.0b3) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.4a2: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.48c) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.840: %OptionalStorage.type = facet_value %f64.761, (%OptionalStorage.impl_witness.4a2) [concrete]
// CHECK:STDOUT:   %Optional.1e6: type = class_type @Optional, @Optional(%OptionalStorage.facet.840) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.4a0: <specific function> = specific_impl_function %impl.elem3.f34, @Iterate.WithSelf.Next(%Iterate.facet.1ec) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.283: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.840) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.ac7: %Optional.HasValue.type.283 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.b0d: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.840) [concrete]
// CHECK:STDOUT:   %Optional.Get.4e9: %Optional.Get.type.b0d = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.93e: <specific function> = specific_function %Optional.HasValue.ac7, @Optional.HasValue(%OptionalStorage.facet.840) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.6d1: <specific function> = specific_function %Optional.Get.4e9, @Optional.Get(%OptionalStorage.facet.840) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.008: type = facet_type <@AddAssignWith, @AddAssignWith(%f64.761)> [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.046: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.06f(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.8c2: %Float.as.AddAssignWith.impl.Op.type.046 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.d71: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.f8f, @Float.as.AddAssignWith.impl.06f(%int_64) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.ea2: %AddAssignWith.type.008 = facet_value %f64.761, (%AddAssignWith.impl_witness.d71) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.80e: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%f64.761, %AddAssignWith.facet.ea2) [concrete]
// CHECK:STDOUT:   %.498: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.80e, %AddAssignWith.facet.ea2 [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.b91: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.06f(%int_64) [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.b4a: %Float.as.AddAssignWith.impl.Op.type.b91 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.specific_fn.768: <specific function> = specific_function %Float.as.AddAssignWith.impl.Op.b4a, @Float.as.AddAssignWith.impl.Op.1(%int_64) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.35f: %SubobjectDestroy.type = facet_value %Optional.1e6, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3c4: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.35f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.176: %Destroy.type = facet_value %Optional.1e6, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.3c4) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.da5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a7c) [concrete]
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
// CHECK:STDOUT:   %facet_value.582: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.8ef, %DestroyImpl.impl_witness.da5, %custom_witness.d60edf.4, %DestroyImpl.impl_witness.29b, %Copy.impl_witness.f88, %custom_witness.8ef, %DestroyImpl.impl_witness.da5, %custom_witness.ed3, %custom_witness.3a7, %custom_witness.499, %custom_witness.15b) [concrete]
// CHECK:STDOUT:   %tuple.type.cb0: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cc6: %SubobjectDestroy.type = facet_value %tuple.type.cb0, (%custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2e6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cc6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d3b: %Destroy.type = facet_value %tuple.type.cb0, (%custom_witness.d60edf.11, %DestroyImpl.impl_witness.2e6) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.19b: <witness> = impl_witness imports.%Iterate.impl_witness_table.162, @T.as_type.as.Iterate.impl(%facet_value.582) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.b10: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.582) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.10f: %T.as_type.as.Iterate.impl.NewCursor.type.b10 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.0c4: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.582) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.e89: %T.as_type.as.Iterate.impl.Next.type.0c4 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.97b: %Iterate_where.type.2ec = facet_value %ConstRange, (%Iterate.impl_witness.19b) [concrete]
// CHECK:STDOUT:   %r.param_patt.a73: %pattern_type.025 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.0b5: %pattern_type.025 = wrapper_binding_pattern r, %r.param_patt.a73 [concrete]
// CHECK:STDOUT:   %Iterate.facet.a82: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.19b) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.279: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.a82) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.c61: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.a82) [concrete]
// CHECK:STDOUT:   %.8c0: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.279, %Iterate.facet.a82 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.10f, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.582) [concrete]
// CHECK:STDOUT:   %.b6fc: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.c61, %Iterate.facet.a82 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.e89, @T.as_type.as.Iterate.impl.Next(%facet_value.582) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.05f: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.d3b) [concrete]
// CHECK:STDOUT:   %complete_type.e83: <witness> = complete_type_witness %tuple.type.cb0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.45b: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f6c)]
// CHECK:STDOUT:   %Core.import_ref.578: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.edf) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.063)]
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.ab9: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.9c5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.050)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.45b, %Core.import_ref.578, %Core.import_ref.eb6, %Core.import_ref.ab9, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.14a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.14a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.d59: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.2a5) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.c58)]
// CHECK:STDOUT:   %Core.import_ref.ae3: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.d60) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.f96)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.162 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.d59, %Core.import_ref.ae3), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cec: @Float.as.Copy.impl.%Float.as.Copy.impl.Op.type (%Float.as.Copy.impl.Op.type.7b6) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.Copy.impl.%Float.as.Copy.impl.Op (constants.%Float.as.Copy.impl.Op.e16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.b5a = impl_witness_table (%Core.import_ref.cec), @Float.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.992: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.162)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.180 = impl_witness_table (%Core.import_ref.992), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f5a: @Float.as.AddAssignWith.impl.06f.%Float.as.AddAssignWith.impl.Op.type (%Float.as.AddAssignWith.impl.Op.type.046) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.AddAssignWith.impl.06f.%Float.as.AddAssignWith.impl.Op (constants.%Float.as.AddAssignWith.impl.Op.8c2)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.f8f = impl_witness_table (%Core.import_ref.f5a), @Float.as.AddAssignWith.impl.06f [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc20_17.2: %Iterate_where.type.2ec) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc20_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.38c)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc20_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.1ec)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.ea5)]
// CHECK:STDOUT:   %.loc24_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc24_19.17 (constants.%.49b)]
// CHECK:STDOUT:   %impl.elem2.loc24_19.2: @TestIterate.%.loc24_19.17 (%.49b) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc24_19.2 (constants.%impl.elem2.c56)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.3: <specific function> = specific_impl_function %impl.elem2.loc24_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc24_19.3 (constants.%specific_impl_fn.54c)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.d7a)]
// CHECK:STDOUT:   %.loc24_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc24_19.18 (constants.%.b80)]
// CHECK:STDOUT:   %impl.elem3.loc24_19.2: @TestIterate.%.loc24_19.18 (%.b80) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc24_19.2 (constants.%impl.elem3.f34)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.4: <specific function> = specific_impl_function %impl.elem3.loc24_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc24_19.4 (constants.%specific_impl_fn.4a0)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc20_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc20_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc24_19.1: @TestIterate.%.loc24_19.17 (%.49b) = impl_witness_access constants.%Iterate.lookup_impl_witness.38c, element2 [symbolic = %impl.elem2.loc24_19.2 (constants.%impl.elem2.c56)]
// CHECK:STDOUT:     %bound_method.loc24_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc24_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_19.1: <specific function> = specific_impl_function %impl.elem2.loc24_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.1ec) [symbolic = %specific_impl_fn.loc24_19.3 (constants.%specific_impl_fn.54c)]
// CHECK:STDOUT:     %bound_method.loc24_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc24_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.33f) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.33f) to %var = call %bound_method.loc24_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc24_19.1: @TestIterate.%.loc24_19.18 (%.b80) = impl_witness_access constants.%Iterate.lookup_impl_witness.38c, element3 [symbolic = %impl.elem3.loc24_19.2 (constants.%impl.elem3.f34)]
// CHECK:STDOUT:     %bound_method.loc24_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc24_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_19.2: <specific function> = specific_impl_function %impl.elem3.loc24_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.1ec) [symbolic = %specific_impl_fn.loc24_19.4 (constants.%specific_impl_fn.4a0)]
// CHECK:STDOUT:     %bound_method.loc24_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc24_19.2
// CHECK:STDOUT:     %.loc24_19.1: ref %Optional.1e6 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.1e6 to %.loc24_19.1 = call %bound_method.loc24_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc24_19.2: ref %Optional.1e6 = temporary %.loc24_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc24_19.3: %Optional.HasValue.type.283 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.HasValue.ac7]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.283 = name_ref HasValue, %.loc24_19.3 [concrete = constants.%Optional.HasValue.ac7]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc24_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.HasValue.specific_fn.93e]
// CHECK:STDOUT:     %bound_method.loc24_19.5: <bound method> = bound_method %.loc24_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc24_19.4: %Optional.1e6 = acquire_value %.loc24_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc24_19.5(%.loc24_19.4)
// CHECK:STDOUT:     %.loc24_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc24_19.6: bool = converted %Optional.HasValue.call, %.loc24_19.5
// CHECK:STDOUT:     if %.loc24_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc24_19.7: %Optional.Get.type.b0d = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.Get.4e9]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.b0d = name_ref Get, %.loc24_19.7 [concrete = constants.%Optional.Get.4e9]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc24_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.Get.specific_fn.6d1]
// CHECK:STDOUT:     %bound_method.loc24_19.6: <bound method> = bound_method %.loc24_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc24_19.8: %Optional.1e6 = acquire_value %.loc24_19.2
// CHECK:STDOUT:     %Optional.Get.call: init %f64.761 = call %bound_method.loc24_19.6(%.loc24_19.8)
// CHECK:STDOUT:     %.loc24_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc24_19.10: %f64.761 = converted %Optional.Get.call, %.loc24_19.9
// CHECK:STDOUT:     %f64.loc24: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:     %i: %f64.761 = wrapper_binding i, %.loc24_19.10
// CHECK:STDOUT:     %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:     %impl.elem0.loc25: %.498 = impl_witness_access constants.%AddAssignWith.impl_witness.d71, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.b4a]
// CHECK:STDOUT:     %bound_method.loc25_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc25
// CHECK:STDOUT:     %specific_fn.loc25: <specific function> = specific_function %impl.elem0.loc25, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.768]
// CHECK:STDOUT:     %bound_method.loc25_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc25
// CHECK:STDOUT:     %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc25_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:     %Destroy.facet.loc24_19.1: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %.loc24_19.11: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc24_19.1 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %Destroy.facet.loc24_19.2: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %.loc24_19.12: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc24_19.2 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc24_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc24_19.3: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %.loc24_19.13: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc24_19.3 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %Destroy.facet.loc24_19.4: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %.loc24_19.14: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc24_19.4 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc24_19.2)
// CHECK:STDOUT:     %.loc24_19.15: %Destroy.type = converted constants.%as_type.33f, constants.%impl.elem1.030 [symbolic = %impl.elem1 (constants.%impl.elem1.030)]
// CHECK:STDOUT:     %.loc24_19.16: %Destroy.type = converted constants.%as_type.33f, constants.%impl.elem1.030 [symbolic = %impl.elem1 (constants.%impl.elem1.030)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24(%self.param: ref %Optional.1e6) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc24_19.1: ref %DefaultOptionalStorage.0bc = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc24_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.0bc, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.0b3) [concrete = constants.%Destroy.facet.2b5]
// CHECK:STDOUT:   %.loc24_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.0bc, %Destroy.facet.loc24_19.1 [concrete = constants.%Destroy.facet.2b5]
// CHECK:STDOUT:   %Destroy.facet.loc24_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.0bc, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.0b3) [concrete = constants.%Destroy.facet.2b5]
// CHECK:STDOUT:   %.loc24_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.0bc, %Destroy.facet.loc24_19.2 [concrete = constants.%Destroy.facet.2b5]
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
// CHECK:STDOUT:   %impl.elem2: %.8c0 = impl_witness_access constants.%Iterate.impl_witness.19b, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.10f]
// CHECK:STDOUT:   %bound_method.loc38_19.1: <bound method> = bound_method %c.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc38_19.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.582) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc38_19.2: <bound method> = bound_method %c.ref, %specific_fn.loc38_19.1
// CHECK:STDOUT:   %var: ref %tuple.type.cb0 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.cb0 to %var = call %bound_method.loc38_19.2(%c.ref)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.b6fc = impl_witness_access constants.%Iterate.impl_witness.19b, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.e89]
// CHECK:STDOUT:   %bound_method.loc38_19.3: <bound method> = bound_method %c.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc38_19.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.582) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc38_19.4: <bound method> = bound_method %c.ref, %specific_fn.loc38_19.2
// CHECK:STDOUT:   %.loc38_19.1: ref %Optional.1e6 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.1e6 to %.loc38_19.1 = call %bound_method.loc38_19.4(%c.ref, %var)
// CHECK:STDOUT:   %.loc38_19.2: ref %Optional.1e6 = temporary %.loc38_19.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc38_19.3: %Optional.HasValue.type.283 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.HasValue.ac7]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.283 = name_ref HasValue, %.loc38_19.3 [concrete = constants.%Optional.HasValue.ac7]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc38_19.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.HasValue.specific_fn.93e]
// CHECK:STDOUT:   %bound_method.loc38_19.5: <bound method> = bound_method %.loc38_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc38_19.4: %Optional.1e6 = acquire_value %.loc38_19.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc38_19.5(%.loc38_19.4)
// CHECK:STDOUT:   %.loc38_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc38_19.6: bool = converted %Optional.HasValue.call, %.loc38_19.5
// CHECK:STDOUT:   if %.loc38_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc38_19.7: %Optional.Get.type.b0d = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.Get.4e9]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.b0d = name_ref Get, %.loc38_19.7 [concrete = constants.%Optional.Get.4e9]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc38_19.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.Get.specific_fn.6d1]
// CHECK:STDOUT:   %bound_method.loc38_19.6: <bound method> = bound_method %.loc38_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc38_19.8: %Optional.1e6 = acquire_value %.loc38_19.2
// CHECK:STDOUT:   %Optional.Get.call: init %f64.761 = call %bound_method.loc38_19.6(%.loc38_19.8)
// CHECK:STDOUT:   %.loc38_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:   %.loc38_19.10: %f64.761 = converted %Optional.Get.call, %.loc38_19.9
// CHECK:STDOUT:   %f64.loc38: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:   %i: %f64.761 = wrapper_binding i, %.loc38_19.10
// CHECK:STDOUT:   %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:   %impl.elem0.loc39: %.498 = impl_witness_access constants.%AddAssignWith.impl_witness.d71, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.b4a]
// CHECK:STDOUT:   %bound_method.loc39_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc39
// CHECK:STDOUT:   %specific_fn.loc39: <specific function> = specific_function %impl.elem0.loc39, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.768]
// CHECK:STDOUT:   %bound_method.loc39_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc39
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc39_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:   %Destroy.facet.loc38_19.1: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %.loc38_19.11: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc38_19.1 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.2: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %.loc38_19.12: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc38_19.2 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc38_19.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc38_19.3: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %.loc38_19.13: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc38_19.3 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.4: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %.loc38_19.14: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc38_19.4 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc38_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc38_19.5: %Destroy.type = facet_value constants.%tuple.type.cb0, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.2e6) [concrete = constants.%Destroy.facet.d3b]
// CHECK:STDOUT:   %.loc38_19.15: %Destroy.type = converted constants.%tuple.type.cb0, %Destroy.facet.loc38_19.5 [concrete = constants.%Destroy.facet.d3b]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.6: %Destroy.type = facet_value constants.%tuple.type.cb0, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.2e6) [concrete = constants.%Destroy.facet.d3b]
// CHECK:STDOUT:   %.loc38_19.16: %Destroy.type = converted constants.%tuple.type.cb0, %Destroy.facet.loc38_19.6 [concrete = constants.%Destroy.facet.d3b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc20_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc20_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc20_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e2c
// CHECK:STDOUT:   %r.param_patt.loc20_59.2 => constants.%r.param_patt.296
// CHECK:STDOUT:   %r.patt.loc20_59.2 => constants.%r.patt.4d5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.97b) {
// CHECK:STDOUT:   %R.patt.loc20_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc20_17.1 => constants.%facet_value.97b
// CHECK:STDOUT:   %R.as_type.loc20_61.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.025
// CHECK:STDOUT:   %r.param_patt.loc20_59.2 => constants.%r.param_patt.a73
// CHECK:STDOUT:   %r.patt.loc20_59.2 => constants.%r.patt.0b5
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc20 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.19b
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.a82
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.279
// CHECK:STDOUT:   %.loc24_19.17 => constants.%.8c0
// CHECK:STDOUT:   %impl.elem2.loc24_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.10f
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.d3b
// CHECK:STDOUT:   %as_type => constants.%tuple.type.cb0
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.e83
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.c61
// CHECK:STDOUT:   %.loc24_19.18 => constants.%.b6fc
// CHECK:STDOUT:   %impl.elem3.loc24_19.2 => constants.%T.as_type.as.Iterate.impl.Next.e89
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.05f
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
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.9c5: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.050: %T.as_type.as.OptionalStorage.impl.Get.type.9c5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.edf: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.063: %T.as_type.as.OptionalStorage.impl.Some.type.edf = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f6c: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.d60: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.f96: %T.as_type.as.Iterate.impl.Next.type.d60 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.2a5: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.c58: %T.as_type.as.Iterate.impl.NewCursor.type.2a5 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.29b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f67) [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.type.7b6: type = fn_type @Float.as.Copy.impl.Op, @Float.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.e16: %Float.as.Copy.impl.Op.type.7b6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.f88: <witness> = impl_witness imports.%Copy.impl_witness_table.b5a, @Float.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.48c: %facet_type.130 = facet_value %f64.761, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.29b, %Copy.impl_witness.f88) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.2ec: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.48c> [concrete]
// CHECK:STDOUT:   %pattern_type.5b8: type = pattern_type %Iterate_where.type.2ec [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.5b8 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.2ec = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.e2c: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.296: %pattern_type.e2c = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.4d5: %pattern_type.e2c = wrapper_binding_pattern r, %r.param_patt.296 [symbolic]
// CHECK:STDOUT:   %i.patt.f52: %pattern_type.667 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.38c: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.1ec: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.38c) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.ea5: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.1ec) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.d7a: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.1ec) [symbolic]
// CHECK:STDOUT:   %.49b: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.ea5, %Iterate.facet.1ec [symbolic]
// CHECK:STDOUT:   %impl.elem2.c56: %.49b = impl_witness_access %Iterate.lookup_impl_witness.38c, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.030: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.38c, element1 [symbolic]
// CHECK:STDOUT:   %as_type.33f: type = facet_access_type %impl.elem1.030 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.54c: <specific function> = specific_impl_function %impl.elem2.c56, @Iterate.WithSelf.NewCursor(%Iterate.facet.1ec) [symbolic]
// CHECK:STDOUT:   %.b80: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.d7a, %Iterate.facet.1ec [symbolic]
// CHECK:STDOUT:   %impl.elem3.f34: %.b80 = impl_witness_access %Iterate.lookup_impl_witness.38c, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.0bc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.48c) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.162: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0b3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.180, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.48c) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.2b5: %Destroy.type = facet_value %DefaultOptionalStorage.0bc, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.0b3) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.4a2: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.48c) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.840: %OptionalStorage.type = facet_value %f64.761, (%OptionalStorage.impl_witness.4a2) [concrete]
// CHECK:STDOUT:   %Optional.1e6: type = class_type @Optional, @Optional(%OptionalStorage.facet.840) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.4a0: <specific function> = specific_impl_function %impl.elem3.f34, @Iterate.WithSelf.Next(%Iterate.facet.1ec) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.283: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.840) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.ac7: %Optional.HasValue.type.283 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.b0d: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.840) [concrete]
// CHECK:STDOUT:   %Optional.Get.4e9: %Optional.Get.type.b0d = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.93e: <specific function> = specific_function %Optional.HasValue.ac7, @Optional.HasValue(%OptionalStorage.facet.840) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.6d1: <specific function> = specific_function %Optional.Get.4e9, @Optional.Get(%OptionalStorage.facet.840) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.008: type = facet_type <@AddAssignWith, @AddAssignWith(%f64.761)> [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.046: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.06f(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.8c2: %Float.as.AddAssignWith.impl.Op.type.046 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.d71: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.f8f, @Float.as.AddAssignWith.impl.06f(%int_64) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.ea2: %AddAssignWith.type.008 = facet_value %f64.761, (%AddAssignWith.impl_witness.d71) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.80e: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%f64.761, %AddAssignWith.facet.ea2) [concrete]
// CHECK:STDOUT:   %.498: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.80e, %AddAssignWith.facet.ea2 [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.b91: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.06f(%int_64) [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.b4a: %Float.as.AddAssignWith.impl.Op.type.b91 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.specific_fn.768: <specific function> = specific_function %Float.as.AddAssignWith.impl.Op.b4a, @Float.as.AddAssignWith.impl.Op.1(%int_64) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc68 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.35f: %SubobjectDestroy.type = facet_value %Optional.1e6, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3c4: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.35f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.176: %Destroy.type = facet_value %Optional.1e6, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.3c4) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5e8: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.211) [concrete]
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
// CHECK:STDOUT:   %facet_value.fcd: %CppRange_where.type.4d3 = facet_value %MutableRange, (%custom_witness.49f, %DestroyImpl.impl_witness.5e8, %custom_witness.d60edf.4, %DestroyImpl.impl_witness.29b, %Copy.impl_witness.f88, %custom_witness.49f, %DestroyImpl.impl_witness.5e8, %custom_witness.8bc, %custom_witness.b81, %custom_witness.b6f, %custom_witness.526) [concrete]
// CHECK:STDOUT:   %tuple.type.edd: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a56: %SubobjectDestroy.type = facet_value %tuple.type.edd, (%custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.790: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a56) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c57: %Destroy.type = facet_value %tuple.type.edd, (%custom_witness.d60edf.11, %DestroyImpl.impl_witness.790) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.cba: <witness> = impl_witness imports.%Iterate.impl_witness_table.162, @T.as_type.as.Iterate.impl(%facet_value.fcd) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.1c2: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.fcd) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.4fb: %T.as_type.as.Iterate.impl.NewCursor.type.1c2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.753: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.fcd) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.9d4: %T.as_type.as.Iterate.impl.Next.type.753 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.4b6: %Iterate_where.type.2ec = facet_value %MutableRange, (%Iterate.impl_witness.cba) [concrete]
// CHECK:STDOUT:   %r.param_patt.aeb: %pattern_type.992 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.892: %pattern_type.992 = wrapper_binding_pattern r, %r.param_patt.aeb [concrete]
// CHECK:STDOUT:   %Iterate.facet.97b: %Iterate.type = facet_value %MutableRange, (%Iterate.impl_witness.cba) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.9a1: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.97b) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.afa: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.97b) [concrete]
// CHECK:STDOUT:   %.0b9: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.9a1, %Iterate.facet.97b [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.4fb, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.fcd) [concrete]
// CHECK:STDOUT:   %.255: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.afa, %Iterate.facet.97b [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.9d4, @T.as_type.as.Iterate.impl.Next(%facet_value.fcd) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.817: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.c57) [concrete]
// CHECK:STDOUT:   %complete_type.2cb: <witness> = complete_type_witness %tuple.type.edd [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.45b: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f6c)]
// CHECK:STDOUT:   %Core.import_ref.578: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.edf) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.063)]
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.ab9: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.9c5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.050)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.45b, %Core.import_ref.578, %Core.import_ref.eb6, %Core.import_ref.ab9, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.14a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.14a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.d59: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.2a5) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.c58)]
// CHECK:STDOUT:   %Core.import_ref.ae3: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.d60) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.f96)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.162 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.d59, %Core.import_ref.ae3), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cec: @Float.as.Copy.impl.%Float.as.Copy.impl.Op.type (%Float.as.Copy.impl.Op.type.7b6) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.Copy.impl.%Float.as.Copy.impl.Op (constants.%Float.as.Copy.impl.Op.e16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.b5a = impl_witness_table (%Core.import_ref.cec), @Float.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.992: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.162)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.180 = impl_witness_table (%Core.import_ref.992), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f5a: @Float.as.AddAssignWith.impl.06f.%Float.as.AddAssignWith.impl.Op.type (%Float.as.AddAssignWith.impl.Op.type.046) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.AddAssignWith.impl.06f.%Float.as.AddAssignWith.impl.Op (constants.%Float.as.AddAssignWith.impl.Op.8c2)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.f8f = impl_witness_table (%Core.import_ref.f5a), @Float.as.AddAssignWith.impl.06f [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc64_17.2: %Iterate_where.type.2ec) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc64_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.38c)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc64_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.1ec)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.ea5)]
// CHECK:STDOUT:   %.loc68_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc68_19.17 (constants.%.49b)]
// CHECK:STDOUT:   %impl.elem2.loc68_19.2: @TestIterate.%.loc68_19.17 (%.49b) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc68_19.2 (constants.%impl.elem2.c56)]
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.3: <specific function> = specific_impl_function %impl.elem2.loc68_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc68_19.3 (constants.%specific_impl_fn.54c)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.d7a)]
// CHECK:STDOUT:   %.loc68_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc68_19.18 (constants.%.b80)]
// CHECK:STDOUT:   %impl.elem3.loc68_19.2: @TestIterate.%.loc68_19.18 (%.b80) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc68_19.2 (constants.%impl.elem3.f34)]
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.4: <specific function> = specific_impl_function %impl.elem3.loc68_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc68_19.4 (constants.%specific_impl_fn.4a0)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc64_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc64_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc68_19.1: @TestIterate.%.loc68_19.17 (%.49b) = impl_witness_access constants.%Iterate.lookup_impl_witness.38c, element2 [symbolic = %impl.elem2.loc68_19.2 (constants.%impl.elem2.c56)]
// CHECK:STDOUT:     %bound_method.loc68_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc68_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc68_19.1: <specific function> = specific_impl_function %impl.elem2.loc68_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.1ec) [symbolic = %specific_impl_fn.loc68_19.3 (constants.%specific_impl_fn.54c)]
// CHECK:STDOUT:     %bound_method.loc68_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc68_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.33f) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.33f) to %var = call %bound_method.loc68_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc68_19.1: @TestIterate.%.loc68_19.18 (%.b80) = impl_witness_access constants.%Iterate.lookup_impl_witness.38c, element3 [symbolic = %impl.elem3.loc68_19.2 (constants.%impl.elem3.f34)]
// CHECK:STDOUT:     %bound_method.loc68_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc68_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc68_19.2: <specific function> = specific_impl_function %impl.elem3.loc68_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.1ec) [symbolic = %specific_impl_fn.loc68_19.4 (constants.%specific_impl_fn.4a0)]
// CHECK:STDOUT:     %bound_method.loc68_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc68_19.2
// CHECK:STDOUT:     %.loc68_19.1: ref %Optional.1e6 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.1e6 to %.loc68_19.1 = call %bound_method.loc68_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc68_19.2: ref %Optional.1e6 = temporary %.loc68_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc68_19.3: %Optional.HasValue.type.283 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.HasValue.ac7]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.283 = name_ref HasValue, %.loc68_19.3 [concrete = constants.%Optional.HasValue.ac7]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc68_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.HasValue.specific_fn.93e]
// CHECK:STDOUT:     %bound_method.loc68_19.5: <bound method> = bound_method %.loc68_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc68_19.4: %Optional.1e6 = acquire_value %.loc68_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc68_19.5(%.loc68_19.4)
// CHECK:STDOUT:     %.loc68_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc68_19.6: bool = converted %Optional.HasValue.call, %.loc68_19.5
// CHECK:STDOUT:     if %.loc68_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc68_19.7: %Optional.Get.type.b0d = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.Get.4e9]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.b0d = name_ref Get, %.loc68_19.7 [concrete = constants.%Optional.Get.4e9]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc68_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.Get.specific_fn.6d1]
// CHECK:STDOUT:     %bound_method.loc68_19.6: <bound method> = bound_method %.loc68_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc68_19.8: %Optional.1e6 = acquire_value %.loc68_19.2
// CHECK:STDOUT:     %Optional.Get.call: init %f64.761 = call %bound_method.loc68_19.6(%.loc68_19.8)
// CHECK:STDOUT:     %.loc68_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc68_19.10: %f64.761 = converted %Optional.Get.call, %.loc68_19.9
// CHECK:STDOUT:     %f64.loc68: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:     %i: %f64.761 = wrapper_binding i, %.loc68_19.10
// CHECK:STDOUT:     %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:     %impl.elem0.loc69: %.498 = impl_witness_access constants.%AddAssignWith.impl_witness.d71, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.b4a]
// CHECK:STDOUT:     %bound_method.loc69_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc69
// CHECK:STDOUT:     %specific_fn.loc69: <specific function> = specific_function %impl.elem0.loc69, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.768]
// CHECK:STDOUT:     %bound_method.loc69_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc69
// CHECK:STDOUT:     %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc69_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:     %Destroy.facet.loc68_19.1: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %.loc68_19.11: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc68_19.1 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %Destroy.facet.loc68_19.2: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %.loc68_19.12: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc68_19.2 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc68_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc68_19.3: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %.loc68_19.13: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc68_19.3 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %Destroy.facet.loc68_19.4: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     %.loc68_19.14: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc68_19.4 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc68_19.2)
// CHECK:STDOUT:     %.loc68_19.15: %Destroy.type = converted constants.%as_type.33f, constants.%impl.elem1.030 [symbolic = %impl.elem1 (constants.%impl.elem1.030)]
// CHECK:STDOUT:     %.loc68_19.16: %Destroy.type = converted constants.%as_type.33f, constants.%impl.elem1.030 [symbolic = %impl.elem1 (constants.%impl.elem1.030)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc68(%self.param: ref %Optional.1e6) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc68_19.1: ref %DefaultOptionalStorage.0bc = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc68_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.0bc, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.0b3) [concrete = constants.%Destroy.facet.2b5]
// CHECK:STDOUT:   %.loc68_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.0bc, %Destroy.facet.loc68_19.1 [concrete = constants.%Destroy.facet.2b5]
// CHECK:STDOUT:   %Destroy.facet.loc68_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.0bc, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.0b3) [concrete = constants.%Destroy.facet.2b5]
// CHECK:STDOUT:   %.loc68_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.0bc, %Destroy.facet.loc68_19.2 [concrete = constants.%Destroy.facet.2b5]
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
// CHECK:STDOUT:   %impl.elem2: %.0b9 = impl_witness_access constants.%Iterate.impl_witness.cba, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.4fb]
// CHECK:STDOUT:   %bound_method.loc82_19.1: <bound method> = bound_method %m.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc82_19.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.fcd) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc82_19.2: <bound method> = bound_method %m.ref, %specific_fn.loc82_19.1
// CHECK:STDOUT:   %var: ref %tuple.type.edd = var_storage invalid
// CHECK:STDOUT:   %.loc82_18.1: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.edd to %var = call %bound_method.loc82_19.2(%.loc82_18.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.255 = impl_witness_access constants.%Iterate.impl_witness.cba, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.9d4]
// CHECK:STDOUT:   %bound_method.loc82_19.3: <bound method> = bound_method %m.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc82_19.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.fcd) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc82_19.4: <bound method> = bound_method %m.ref, %specific_fn.loc82_19.2
// CHECK:STDOUT:   %.loc82_19.1: ref %Optional.1e6 = temporary_storage
// CHECK:STDOUT:   %.loc82_18.2: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.1e6 to %.loc82_19.1 = call %bound_method.loc82_19.4(%.loc82_18.2, %var)
// CHECK:STDOUT:   %.loc82_19.2: ref %Optional.1e6 = temporary %.loc82_19.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc82_19.3: %Optional.HasValue.type.283 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.HasValue.ac7]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.283 = name_ref HasValue, %.loc82_19.3 [concrete = constants.%Optional.HasValue.ac7]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc82_19.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.HasValue.specific_fn.93e]
// CHECK:STDOUT:   %bound_method.loc82_19.5: <bound method> = bound_method %.loc82_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc82_19.4: %Optional.1e6 = acquire_value %.loc82_19.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc82_19.5(%.loc82_19.4)
// CHECK:STDOUT:   %.loc82_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc82_19.6: bool = converted %Optional.HasValue.call, %.loc82_19.5
// CHECK:STDOUT:   if %.loc82_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc82_19.7: %Optional.Get.type.b0d = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.Get.4e9]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.b0d = name_ref Get, %.loc82_19.7 [concrete = constants.%Optional.Get.4e9]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc82_19.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.840) [concrete = constants.%Optional.Get.specific_fn.6d1]
// CHECK:STDOUT:   %bound_method.loc82_19.6: <bound method> = bound_method %.loc82_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc82_19.8: %Optional.1e6 = acquire_value %.loc82_19.2
// CHECK:STDOUT:   %Optional.Get.call: init %f64.761 = call %bound_method.loc82_19.6(%.loc82_19.8)
// CHECK:STDOUT:   %.loc82_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:   %.loc82_19.10: %f64.761 = converted %Optional.Get.call, %.loc82_19.9
// CHECK:STDOUT:   %f64.loc82: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:   %i: %f64.761 = wrapper_binding i, %.loc82_19.10
// CHECK:STDOUT:   %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:   %impl.elem0.loc83: %.498 = impl_witness_access constants.%AddAssignWith.impl_witness.d71, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.b4a]
// CHECK:STDOUT:   %bound_method.loc83_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc83
// CHECK:STDOUT:   %specific_fn.loc83: <specific function> = specific_function %impl.elem0.loc83, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.768]
// CHECK:STDOUT:   %bound_method.loc83_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc83
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc83_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:   %Destroy.facet.loc82_19.1: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %.loc82_19.11: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc82_19.1 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.2: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %.loc82_19.12: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc82_19.2 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc82_19.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc82_19.3: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %.loc82_19.13: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc82_19.3 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.4: %Destroy.type = facet_value constants.%Optional.1e6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.3c4) [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   %.loc82_19.14: %Destroy.type = converted constants.%Optional.1e6, %Destroy.facet.loc82_19.4 [concrete = constants.%Destroy.facet.176]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc82_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc82_19.5: %Destroy.type = facet_value constants.%tuple.type.edd, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.790) [concrete = constants.%Destroy.facet.c57]
// CHECK:STDOUT:   %.loc82_19.15: %Destroy.type = converted constants.%tuple.type.edd, %Destroy.facet.loc82_19.5 [concrete = constants.%Destroy.facet.c57]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.6: %Destroy.type = facet_value constants.%tuple.type.edd, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.790) [concrete = constants.%Destroy.facet.c57]
// CHECK:STDOUT:   %.loc82_19.16: %Destroy.type = converted constants.%tuple.type.edd, %Destroy.facet.loc82_19.6 [concrete = constants.%Destroy.facet.c57]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc64_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc64_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc64_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e2c
// CHECK:STDOUT:   %r.param_patt.loc64_59.2 => constants.%r.param_patt.296
// CHECK:STDOUT:   %r.patt.loc64_59.2 => constants.%r.patt.4d5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.4b6) {
// CHECK:STDOUT:   %R.patt.loc64_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc64_17.1 => constants.%facet_value.4b6
// CHECK:STDOUT:   %R.as_type.loc64_61.1 => constants.%MutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.992
// CHECK:STDOUT:   %r.param_patt.loc64_59.2 => constants.%r.param_patt.aeb
// CHECK:STDOUT:   %r.patt.loc64_59.2 => constants.%r.patt.892
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc64 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.cba
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.97b
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.9a1
// CHECK:STDOUT:   %.loc68_19.17 => constants.%.0b9
// CHECK:STDOUT:   %impl.elem2.loc68_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.4fb
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.c57
// CHECK:STDOUT:   %as_type => constants.%tuple.type.edd
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.2cb
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.afa
// CHECK:STDOUT:   %.loc68_19.18 => constants.%.255
// CHECK:STDOUT:   %impl.elem3.loc68_19.2 => constants.%T.as_type.as.Iterate.impl.Next.9d4
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.817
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
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.9c5: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.050: %T.as_type.as.OptionalStorage.impl.Get.type.9c5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.edf: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.063: %T.as_type.as.OptionalStorage.impl.Some.type.edf = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f6c: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.d60: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.f96: %T.as_type.as.Iterate.impl.Next.type.d60 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.2a5: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.c58: %T.as_type.as.Iterate.impl.NewCursor.type.2a5 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.7f0: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f05) [concrete]
// CHECK:STDOUT:   %const.dd6: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.69c: type = ptr_type %const.dd6 [concrete]
// CHECK:STDOUT:   %ptr.233: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.e8b65f.2: type = fn_type @ValueType.Op.2 [concrete]
// CHECK:STDOUT:   %ValueType.Op.70766f.2: %ValueType.Op.type.e8b65f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b11: <witness> = custom_witness (%ValueType.Op.70766f.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.8a0: %facet_type.130 = facet_value %ValueType, (%custom_witness.42c, %DestroyImpl.impl_witness.7f0, %custom_witness.b11) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.dc0: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.8a0> [concrete]
// CHECK:STDOUT:   %pattern_type.325: type = pattern_type %Iterate_where.type.dc0 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.325 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.dc0 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.8c7: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.171: %pattern_type.8c7 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.f10: %pattern_type.8c7 = wrapper_binding_pattern r, %r.param_patt.171 [symbolic]
// CHECK:STDOUT:   %i.patt.7b3: %pattern_type.c43 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.0b2: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.28c: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.0b2) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.e00: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.28c) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.706: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.28c) [symbolic]
// CHECK:STDOUT:   %.2fc: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.e00, %Iterate.facet.28c [symbolic]
// CHECK:STDOUT:   %impl.elem2.7b0: %.2fc = impl_witness_access %Iterate.lookup_impl_witness.0b2, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.0f0: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.0b2, element1 [symbolic]
// CHECK:STDOUT:   %as_type.ed6: type = facet_access_type %impl.elem1.0f0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.18d: <specific function> = specific_impl_function %impl.elem2.7b0, @Iterate.WithSelf.NewCursor(%Iterate.facet.28c) [symbolic]
// CHECK:STDOUT:   %.c5b: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.706, %Iterate.facet.28c [symbolic]
// CHECK:STDOUT:   %impl.elem3.005: %.c5b = impl_witness_access %Iterate.lookup_impl_witness.0b2, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.1aa: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.8a0) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.162: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0d3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.180, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.8a0) [concrete]
// CHECK:STDOUT:   %Destroy.facet.268: %Destroy.type = facet_value %ValueType, (%custom_witness.42c, %DestroyImpl.impl_witness.7f0) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.2d4: %Destroy.type = facet_value %DefaultOptionalStorage.1aa, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.0d3) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.d56: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.8a0) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.989: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.d56) [concrete]
// CHECK:STDOUT:   %Optional.38c: type = class_type @Optional, @Optional(%OptionalStorage.facet.989) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.ff4: <specific function> = specific_impl_function %impl.elem3.005, @Iterate.WithSelf.Next(%Iterate.facet.28c) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.880: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.989) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.de1: %Optional.HasValue.type.880 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.4e8: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.989) [concrete]
// CHECK:STDOUT:   %Optional.Get.1d7: %Optional.Get.type.4e8 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.ea3: <specific function> = specific_function %Optional.HasValue.de1, @Optional.HasValue(%OptionalStorage.facet.989) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.799: <specific function> = specific_function %Optional.Get.1d7, @Optional.Get(%OptionalStorage.facet.989) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc31 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a3b: %SubobjectDestroy.type = facet_value %Optional.38c, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a83: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a3b) [concrete]
// CHECK:STDOUT:   %Destroy.facet.289: %Destroy.type = facet_value %Optional.38c, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.a83) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.50c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.636) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.1: %Iterator.Op.type.1ddfc7.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d25: <witness> = custom_witness (%ValueType, %Iterator.Op.99145f.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.2: %Iterator.Op.type.1ddfc7.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.1e6: <witness> = custom_witness (%Iterator.Op.99145f.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.341: %SubobjectDestroy.type = facet_value %Iterator, (%custom_witness.1e6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.94b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.341) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.3: %Iterator.Op.type.1ddfc7.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.cee: <witness> = custom_witness (%Iterator.Op.99145f.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0d1: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Sentinel) [concrete]
// CHECK:STDOUT:   %facet_value.daa: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.280, %DestroyImpl.impl_witness.50c, %custom_witness.42c, %DestroyImpl.impl_witness.7f0, %custom_witness.b11, %custom_witness.1e6, %DestroyImpl.impl_witness.94b, %custom_witness.d25, %custom_witness.cee, %custom_witness.0d1, %custom_witness.db4) [concrete]
// CHECK:STDOUT:   %tuple.type.f39: type = tuple_type (%Iterator, %Sentinel) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b52: %SubobjectDestroy.type = facet_value %tuple.type.f39, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f26: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b52) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e1b: %Destroy.type = facet_value %tuple.type.f39, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.f26) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.8ba: <witness> = impl_witness imports.%Iterate.impl_witness_table.162, @T.as_type.as.Iterate.impl(%facet_value.daa) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.2f0: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.daa) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.72a: %T.as_type.as.Iterate.impl.NewCursor.type.2f0 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.486: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.daa) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.1dd: %T.as_type.as.Iterate.impl.Next.type.486 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.756: %Iterate_where.type.dc0 = facet_value %ConstRange, (%Iterate.impl_witness.8ba) [concrete]
// CHECK:STDOUT:   %r.param_patt.ac5: %pattern_type.c1d = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.97f: %pattern_type.c1d = wrapper_binding_pattern r, %r.param_patt.ac5 [concrete]
// CHECK:STDOUT:   %Iterate.facet.27e: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.8ba) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.fda: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.27e) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.a81: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.27e) [concrete]
// CHECK:STDOUT:   %.c0f: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.fda, %Iterate.facet.27e [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.72a, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.daa) [concrete]
// CHECK:STDOUT:   %.507: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.a81, %Iterate.facet.27e [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.1dd, @T.as_type.as.Iterate.impl.Next(%facet_value.daa) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.93f: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.e1b) [concrete]
// CHECK:STDOUT:   %complete_type.1a7: <witness> = complete_type_witness %tuple.type.f39 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .DiffADL = %DiffADL
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.45b: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f6c)]
// CHECK:STDOUT:   %Core.import_ref.578: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.edf) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.063)]
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.ab9: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.9c5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.050)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.45b, %Core.import_ref.578, %Core.import_ref.eb6, %Core.import_ref.ab9, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.14a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.14a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.d59: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.2a5) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.c58)]
// CHECK:STDOUT:   %Core.import_ref.ae3: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.d60) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.f96)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.162 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.d59, %Core.import_ref.ae3), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %DiffADL: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .ValueType = %ValueType.decl
// CHECK:STDOUT:     .ConstRange = %ConstRange.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ValueType.decl: type = class_decl @ValueType [concrete = constants.%ValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.992: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.162)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.180 = impl_witness_table (%Core.import_ref.992), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ConstRange.decl: type = class_decl @ConstRange [concrete = constants.%ConstRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc27_17.2: %Iterate_where.type.dc0) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc27_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.0b2)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc27_79.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.28c)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.e00)]
// CHECK:STDOUT:   %.loc31_37.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc31_37.20 (constants.%.2fc)]
// CHECK:STDOUT:   %impl.elem2.loc31_37.2: @TestIterate.%.loc31_37.20 (%.2fc) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc31_37.2 (constants.%impl.elem2.7b0)]
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.3: <specific function> = specific_impl_function %impl.elem2.loc31_37.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc31_37.3 (constants.%specific_impl_fn.18d)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.706)]
// CHECK:STDOUT:   %.loc31_37.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc31_37.21 (constants.%.c5b)]
// CHECK:STDOUT:   %impl.elem3.loc31_37.2: @TestIterate.%.loc31_37.21 (%.c5b) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc31_37.2 (constants.%impl.elem3.005)]
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.4: <specific function> = specific_impl_function %impl.elem3.loc31_37.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc31_37.4 (constants.%specific_impl_fn.ff4)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc27_79.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.c43 = value_binding_pattern i [concrete = constants.%i.patt.7b3]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc27_79.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc31_37.1: @TestIterate.%.loc31_37.20 (%.2fc) = impl_witness_access constants.%Iterate.lookup_impl_witness.0b2, element2 [symbolic = %impl.elem2.loc31_37.2 (constants.%impl.elem2.7b0)]
// CHECK:STDOUT:     %bound_method.loc31_37.1: <bound method> = bound_method %r.ref, %impl.elem2.loc31_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc31_37.1: <specific function> = specific_impl_function %impl.elem2.loc31_37.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.28c) [symbolic = %specific_impl_fn.loc31_37.3 (constants.%specific_impl_fn.18d)]
// CHECK:STDOUT:     %bound_method.loc31_37.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc31_37.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.ed6) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.ed6) to %var = call %bound_method.loc31_37.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc31_37.1: @TestIterate.%.loc31_37.21 (%.c5b) = impl_witness_access constants.%Iterate.lookup_impl_witness.0b2, element3 [symbolic = %impl.elem3.loc31_37.2 (constants.%impl.elem3.005)]
// CHECK:STDOUT:     %bound_method.loc31_37.3: <bound method> = bound_method %r.ref, %impl.elem3.loc31_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc31_37.2: <specific function> = specific_impl_function %impl.elem3.loc31_37.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.28c) [symbolic = %specific_impl_fn.loc31_37.4 (constants.%specific_impl_fn.ff4)]
// CHECK:STDOUT:     %bound_method.loc31_37.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc31_37.2
// CHECK:STDOUT:     %.loc31_37.1: ref %Optional.38c = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.38c to %.loc31_37.1 = call %bound_method.loc31_37.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc31_37.2: ref %Optional.38c = temporary %.loc31_37.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc31_37.3: %Optional.HasValue.type.880 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.989) [concrete = constants.%Optional.HasValue.de1]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.880 = name_ref HasValue, %.loc31_37.3 [concrete = constants.%Optional.HasValue.de1]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc31_37.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.989) [concrete = constants.%Optional.HasValue.specific_fn.ea3]
// CHECK:STDOUT:     %bound_method.loc31_37.5: <bound method> = bound_method %.loc31_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc31_37.4: %Optional.38c = acquire_value %.loc31_37.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc31_37.5(%.loc31_37.4)
// CHECK:STDOUT:     %.loc31_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc31_37.6: bool = converted %Optional.HasValue.call, %.loc31_37.5
// CHECK:STDOUT:     if %.loc31_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc31_37.7: %Optional.Get.type.4e8 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.989) [concrete = constants.%Optional.Get.1d7]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.4e8 = name_ref Get, %.loc31_37.7 [concrete = constants.%Optional.Get.1d7]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc31_37.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.989) [concrete = constants.%Optional.Get.specific_fn.799]
// CHECK:STDOUT:     %bound_method.loc31_37.6: <bound method> = bound_method %.loc31_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc31_37.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc31_37.9: %Optional.38c = acquire_value %.loc31_37.2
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
// CHECK:STDOUT:     %Destroy.facet.loc31_37.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.7f0) [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:     %.loc31_37.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc31_37.1 [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.7f0) [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:     %.loc31_37.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc31_37.2 [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc31_37.10)
// CHECK:STDOUT:     %Destroy.facet.loc31_37.3: %Destroy.type = facet_value constants.%Optional.38c, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a83) [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:     %.loc31_37.14: %Destroy.type = converted constants.%Optional.38c, %Destroy.facet.loc31_37.3 [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.4: %Destroy.type = facet_value constants.%Optional.38c, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a83) [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:     %.loc31_37.15: %Destroy.type = converted constants.%Optional.38c, %Destroy.facet.loc31_37.4 [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc31_37.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc31_37.5: %Destroy.type = facet_value constants.%Optional.38c, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a83) [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:     %.loc31_37.16: %Destroy.type = converted constants.%Optional.38c, %Destroy.facet.loc31_37.5 [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.6: %Destroy.type = facet_value constants.%Optional.38c, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a83) [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:     %.loc31_37.17: %Destroy.type = converted constants.%Optional.38c, %Destroy.facet.loc31_37.6 [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc31_37.2)
// CHECK:STDOUT:     %.loc31_37.18: %Destroy.type = converted constants.%as_type.ed6, constants.%impl.elem1.0f0 [symbolic = %impl.elem1 (constants.%impl.elem1.0f0)]
// CHECK:STDOUT:     %.loc31_37.19: %Destroy.type = converted constants.%as_type.ed6, constants.%impl.elem1.0f0 [symbolic = %impl.elem1 (constants.%impl.elem1.0f0)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31(%self.param: ref %Optional.38c) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc31_37.1: ref %DefaultOptionalStorage.1aa = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc31_37.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.1aa, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.0d3) [concrete = constants.%Destroy.facet.2d4]
// CHECK:STDOUT:   %.loc31_37.2: %Destroy.type = converted constants.%DefaultOptionalStorage.1aa, %Destroy.facet.loc31_37.1 [concrete = constants.%Destroy.facet.2d4]
// CHECK:STDOUT:   %Destroy.facet.loc31_37.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.1aa, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.0d3) [concrete = constants.%Destroy.facet.2d4]
// CHECK:STDOUT:   %.loc31_37.3: %Destroy.type = converted constants.%DefaultOptionalStorage.1aa, %Destroy.facet.loc31_37.2 [concrete = constants.%Destroy.facet.2d4]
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
// CHECK:STDOUT:   %impl.elem2: %.c0f = impl_witness_access constants.%Iterate.impl_witness.8ba, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.72a]
// CHECK:STDOUT:   %bound_method.loc45_37.1: <bound method> = bound_method %c.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc45_37.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.daa) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_37.2: <bound method> = bound_method %c.ref, %specific_fn.loc45_37.1
// CHECK:STDOUT:   %var: ref %tuple.type.f39 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.f39 to %var = call %bound_method.loc45_37.2(%c.ref)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.507 = impl_witness_access constants.%Iterate.impl_witness.8ba, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.1dd]
// CHECK:STDOUT:   %bound_method.loc45_37.3: <bound method> = bound_method %c.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc45_37.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.daa) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_37.4: <bound method> = bound_method %c.ref, %specific_fn.loc45_37.2
// CHECK:STDOUT:   %.loc45_37.1: ref %Optional.38c = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.38c to %.loc45_37.1 = call %bound_method.loc45_37.4(%c.ref, %var)
// CHECK:STDOUT:   %.loc45_37.2: ref %Optional.38c = temporary %.loc45_37.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc45_37.3: %Optional.HasValue.type.880 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.989) [concrete = constants.%Optional.HasValue.de1]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.880 = name_ref HasValue, %.loc45_37.3 [concrete = constants.%Optional.HasValue.de1]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc45_37.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.989) [concrete = constants.%Optional.HasValue.specific_fn.ea3]
// CHECK:STDOUT:   %bound_method.loc45_37.5: <bound method> = bound_method %.loc45_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc45_37.4: %Optional.38c = acquire_value %.loc45_37.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc45_37.5(%.loc45_37.4)
// CHECK:STDOUT:   %.loc45_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc45_37.6: bool = converted %Optional.HasValue.call, %.loc45_37.5
// CHECK:STDOUT:   if %.loc45_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc45_37.7: %Optional.Get.type.4e8 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.989) [concrete = constants.%Optional.Get.1d7]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.4e8 = name_ref Get, %.loc45_37.7 [concrete = constants.%Optional.Get.1d7]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc45_37.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.989) [concrete = constants.%Optional.Get.specific_fn.799]
// CHECK:STDOUT:   %bound_method.loc45_37.6: <bound method> = bound_method %.loc45_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc45_37.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:   %.loc45_37.9: %Optional.38c = acquire_value %.loc45_37.2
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
// CHECK:STDOUT:   %Destroy.facet.loc45_37.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.7f0) [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   %.loc45_37.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc45_37.1 [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.7f0) [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   %.loc45_37.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc45_37.2 [concrete = constants.%Destroy.facet.268]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc45_37.10)
// CHECK:STDOUT:   %Destroy.facet.loc45_37.3: %Destroy.type = facet_value constants.%Optional.38c, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a83) [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:   %.loc45_37.14: %Destroy.type = converted constants.%Optional.38c, %Destroy.facet.loc45_37.3 [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.4: %Destroy.type = facet_value constants.%Optional.38c, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a83) [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:   %.loc45_37.15: %Destroy.type = converted constants.%Optional.38c, %Destroy.facet.loc45_37.4 [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc45_37.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc45_37.5: %Destroy.type = facet_value constants.%Optional.38c, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a83) [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:   %.loc45_37.16: %Destroy.type = converted constants.%Optional.38c, %Destroy.facet.loc45_37.5 [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.6: %Destroy.type = facet_value constants.%Optional.38c, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.a83) [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:   %.loc45_37.17: %Destroy.type = converted constants.%Optional.38c, %Destroy.facet.loc45_37.6 [concrete = constants.%Destroy.facet.289]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc45_37.2)
// CHECK:STDOUT:   %Destroy.facet.loc45_37.7: %Destroy.type = facet_value constants.%tuple.type.f39, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.f26) [concrete = constants.%Destroy.facet.e1b]
// CHECK:STDOUT:   %.loc45_37.18: %Destroy.type = converted constants.%tuple.type.f39, %Destroy.facet.loc45_37.7 [concrete = constants.%Destroy.facet.e1b]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.8: %Destroy.type = facet_value constants.%tuple.type.f39, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.f26) [concrete = constants.%Destroy.facet.e1b]
// CHECK:STDOUT:   %.loc45_37.19: %Destroy.type = converted constants.%tuple.type.f39, %Destroy.facet.loc45_37.8 [concrete = constants.%Destroy.facet.e1b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc27_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc27_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc27_79.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8c7
// CHECK:STDOUT:   %r.param_patt.loc27_77.2 => constants.%r.param_patt.171
// CHECK:STDOUT:   %r.patt.loc27_77.2 => constants.%r.patt.f10
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.756) {
// CHECK:STDOUT:   %R.patt.loc27_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc27_17.1 => constants.%facet_value.756
// CHECK:STDOUT:   %R.as_type.loc27_79.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c1d
// CHECK:STDOUT:   %r.param_patt.loc27_77.2 => constants.%r.param_patt.ac5
// CHECK:STDOUT:   %r.patt.loc27_77.2 => constants.%r.patt.97f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc27 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.8ba
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.27e
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.fda
// CHECK:STDOUT:   %.loc31_37.20 => constants.%.c0f
// CHECK:STDOUT:   %impl.elem2.loc31_37.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.72a
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.e1b
// CHECK:STDOUT:   %as_type => constants.%tuple.type.f39
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.1a7
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.a81
// CHECK:STDOUT:   %.loc31_37.21 => constants.%.507
// CHECK:STDOUT:   %impl.elem3.loc31_37.2 => constants.%T.as_type.as.Iterate.impl.Next.1dd
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.93f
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
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.9c5: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.050: %T.as_type.as.OptionalStorage.impl.Get.type.9c5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %ValueType: type = class_type @ValueType [concrete]
// CHECK:STDOUT:   %pattern_type.d2d: type = pattern_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.ebbfcc.1: type = fn_type @ValueType.Op.1 [concrete]
// CHECK:STDOUT:   %ValueType.Op.1d673b.1: %ValueType.Op.type.ebbfcc.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5eef: <witness> = custom_witness (%ValueType.Op.1d673b.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f02: %SubobjectDestroy.type = facet_value %ValueType, (%custom_witness.5eef) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.557: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f02) [concrete]
// CHECK:STDOUT:   %const.91f: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.5f4: type = ptr_type %const.91f [concrete]
// CHECK:STDOUT:   %ptr.9c6: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.ebbfcc.2: type = fn_type @ValueType.Op.2 [concrete]
// CHECK:STDOUT:   %ValueType.Op.1d673b.2: %ValueType.Op.type.ebbfcc.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.57b: <witness> = custom_witness (%ValueType.Op.1d673b.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.de7: %facet_type.130 = facet_value %ValueType, (%custom_witness.5eef, %DestroyImpl.impl_witness.557, %custom_witness.57b) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.135: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.de7> [concrete]
// CHECK:STDOUT:   %pattern_type.a5a: type = pattern_type %Iterate_where.type.135 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.a5a = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.135 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.806: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.806 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt: %pattern_type.806 = wrapper_binding_pattern r, %r.param_patt [symbolic]
// CHECK:STDOUT:   %i.patt.479: %pattern_type.d2d = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.96b: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.761: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.96b) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.0a1: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.761) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.cc6: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.761) [symbolic]
// CHECK:STDOUT:   %.abd: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.0a1, %Iterate.facet.761 [symbolic]
// CHECK:STDOUT:   %impl.elem2.c99: %.abd = impl_witness_access %Iterate.lookup_impl_witness.96b, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.7e2: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.96b, element1 [symbolic]
// CHECK:STDOUT:   %as_type.bfe: type = facet_access_type %impl.elem1.7e2 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.cab: <specific function> = specific_impl_function %impl.elem2.c99, @Iterate.WithSelf.NewCursor(%Iterate.facet.761) [symbolic]
// CHECK:STDOUT:   %.25f: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.cc6, %Iterate.facet.761 [symbolic]
// CHECK:STDOUT:   %impl.elem3.644: %.25f = impl_witness_access %Iterate.lookup_impl_witness.96b, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.ae8: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.de7) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.162: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.35c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.180, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.de7) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d23: %Destroy.type = facet_value %ValueType, (%custom_witness.5eef, %DestroyImpl.impl_witness.557) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.088: %Destroy.type = facet_value %DefaultOptionalStorage.ae8, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.35c) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.91e: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.de7) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.039: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.91e) [concrete]
// CHECK:STDOUT:   %Optional.2d5: type = class_type @Optional, @Optional(%OptionalStorage.facet.039) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.592: <specific function> = specific_impl_function %impl.elem3.644, @Iterate.WithSelf.Next(%Iterate.facet.761) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.347: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.039) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.86b: %Optional.HasValue.type.347 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.c50: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.039) [concrete]
// CHECK:STDOUT:   %Optional.Get.ac7: %Optional.Get.type.c50 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.818: <specific function> = specific_function %Optional.HasValue.86b, @Optional.HasValue(%OptionalStorage.facet.039) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.ac7, @Optional.Get(%OptionalStorage.facet.039) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc73 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4df: %SubobjectDestroy.type = facet_value %Optional.2d5, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b9c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4df) [concrete]
// CHECK:STDOUT:   %Destroy.facet.aa2: %Destroy.type = facet_value %Optional.2d5, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.b9c) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.ab9: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.9c5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.050)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.8c9, %Core.import_ref.f3c, %Core.import_ref.eb6, %Core.import_ref.ab9, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.14a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.14a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %DiffMutableADL: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .ValueType = %ValueType.decl
// CHECK:STDOUT:     .MutableRange = %MutableRange.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ValueType.decl: type = class_decl @ValueType [concrete = constants.%ValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.992: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.162)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.180 = impl_witness_table (%Core.import_ref.992), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MutableRange.decl: type = class_decl @MutableRange [concrete = constants.%MutableRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc69_17.2: %Iterate_where.type.135) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc69_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.96b)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc69_86.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.761)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.0a1)]
// CHECK:STDOUT:   %.loc73_44.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc73_44.20 (constants.%.abd)]
// CHECK:STDOUT:   %impl.elem2.loc73_44.2: @TestIterate.%.loc73_44.20 (%.abd) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc73_44.2 (constants.%impl.elem2.c99)]
// CHECK:STDOUT:   %specific_impl_fn.loc73_44.3: <specific function> = specific_impl_function %impl.elem2.loc73_44.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc73_44.3 (constants.%specific_impl_fn.cab)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.cc6)]
// CHECK:STDOUT:   %.loc73_44.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc73_44.21 (constants.%.25f)]
// CHECK:STDOUT:   %impl.elem3.loc73_44.2: @TestIterate.%.loc73_44.21 (%.25f) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc73_44.2 (constants.%impl.elem3.644)]
// CHECK:STDOUT:   %specific_impl_fn.loc73_44.4: <specific function> = specific_impl_function %impl.elem3.loc73_44.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc73_44.4 (constants.%specific_impl_fn.592)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc69_86.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.d2d = value_binding_pattern i [concrete = constants.%i.patt.479]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc69_86.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc73_44.1: @TestIterate.%.loc73_44.20 (%.abd) = impl_witness_access constants.%Iterate.lookup_impl_witness.96b, element2 [symbolic = %impl.elem2.loc73_44.2 (constants.%impl.elem2.c99)]
// CHECK:STDOUT:     %bound_method.loc73_44.1: <bound method> = bound_method %r.ref, %impl.elem2.loc73_44.1
// CHECK:STDOUT:     %specific_impl_fn.loc73_44.1: <specific function> = specific_impl_function %impl.elem2.loc73_44.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.761) [symbolic = %specific_impl_fn.loc73_44.3 (constants.%specific_impl_fn.cab)]
// CHECK:STDOUT:     %bound_method.loc73_44.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc73_44.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.bfe) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.bfe) to %var = call %bound_method.loc73_44.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc73_44.1: @TestIterate.%.loc73_44.21 (%.25f) = impl_witness_access constants.%Iterate.lookup_impl_witness.96b, element3 [symbolic = %impl.elem3.loc73_44.2 (constants.%impl.elem3.644)]
// CHECK:STDOUT:     %bound_method.loc73_44.3: <bound method> = bound_method %r.ref, %impl.elem3.loc73_44.1
// CHECK:STDOUT:     %specific_impl_fn.loc73_44.2: <specific function> = specific_impl_function %impl.elem3.loc73_44.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.761) [symbolic = %specific_impl_fn.loc73_44.4 (constants.%specific_impl_fn.592)]
// CHECK:STDOUT:     %bound_method.loc73_44.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc73_44.2
// CHECK:STDOUT:     %.loc73_44.1: ref %Optional.2d5 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.2d5 to %.loc73_44.1 = call %bound_method.loc73_44.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc73_44.2: ref %Optional.2d5 = temporary %.loc73_44.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc73_44.3: %Optional.HasValue.type.347 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.039) [concrete = constants.%Optional.HasValue.86b]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.347 = name_ref HasValue, %.loc73_44.3 [concrete = constants.%Optional.HasValue.86b]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc73_44.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.039) [concrete = constants.%Optional.HasValue.specific_fn.818]
// CHECK:STDOUT:     %bound_method.loc73_44.5: <bound method> = bound_method %.loc73_44.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc73_44.4: %Optional.2d5 = acquire_value %.loc73_44.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc73_44.5(%.loc73_44.4)
// CHECK:STDOUT:     %.loc73_44.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc73_44.6: bool = converted %Optional.HasValue.call, %.loc73_44.5
// CHECK:STDOUT:     if %.loc73_44.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc73_44.7: %Optional.Get.type.c50 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.039) [concrete = constants.%Optional.Get.ac7]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.c50 = name_ref Get, %.loc73_44.7 [concrete = constants.%Optional.Get.ac7]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc73_44.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.039) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:     %bound_method.loc73_44.6: <bound method> = bound_method %.loc73_44.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc73_44.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc73_44.9: %Optional.2d5 = acquire_value %.loc73_44.2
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
// CHECK:STDOUT:     %Destroy.facet.loc73_44.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.5eef, constants.%DestroyImpl.impl_witness.557) [concrete = constants.%Destroy.facet.d23]
// CHECK:STDOUT:     %.loc73_44.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc73_44.1 [concrete = constants.%Destroy.facet.d23]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.5eef, constants.%DestroyImpl.impl_witness.557) [concrete = constants.%Destroy.facet.d23]
// CHECK:STDOUT:     %.loc73_44.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc73_44.2 [concrete = constants.%Destroy.facet.d23]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc73_44.10)
// CHECK:STDOUT:     %Destroy.facet.loc73_44.3: %Destroy.type = facet_value constants.%Optional.2d5, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.b9c) [concrete = constants.%Destroy.facet.aa2]
// CHECK:STDOUT:     %.loc73_44.14: %Destroy.type = converted constants.%Optional.2d5, %Destroy.facet.loc73_44.3 [concrete = constants.%Destroy.facet.aa2]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.4: %Destroy.type = facet_value constants.%Optional.2d5, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.b9c) [concrete = constants.%Destroy.facet.aa2]
// CHECK:STDOUT:     %.loc73_44.15: %Destroy.type = converted constants.%Optional.2d5, %Destroy.facet.loc73_44.4 [concrete = constants.%Destroy.facet.aa2]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc73_44.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc73_44.5: %Destroy.type = facet_value constants.%Optional.2d5, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.b9c) [concrete = constants.%Destroy.facet.aa2]
// CHECK:STDOUT:     %.loc73_44.16: %Destroy.type = converted constants.%Optional.2d5, %Destroy.facet.loc73_44.5 [concrete = constants.%Destroy.facet.aa2]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.6: %Destroy.type = facet_value constants.%Optional.2d5, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.b9c) [concrete = constants.%Destroy.facet.aa2]
// CHECK:STDOUT:     %.loc73_44.17: %Destroy.type = converted constants.%Optional.2d5, %Destroy.facet.loc73_44.6 [concrete = constants.%Destroy.facet.aa2]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc73_44.2)
// CHECK:STDOUT:     %.loc73_44.18: %Destroy.type = converted constants.%as_type.bfe, constants.%impl.elem1.7e2 [symbolic = %impl.elem1 (constants.%impl.elem1.7e2)]
// CHECK:STDOUT:     %.loc73_44.19: %Destroy.type = converted constants.%as_type.bfe, constants.%impl.elem1.7e2 [symbolic = %impl.elem1 (constants.%impl.elem1.7e2)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc73(%self.param: ref %Optional.2d5) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc73_44.1: ref %DefaultOptionalStorage.ae8 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc73_44.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.ae8, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.35c) [concrete = constants.%Destroy.facet.088]
// CHECK:STDOUT:   %.loc73_44.2: %Destroy.type = converted constants.%DefaultOptionalStorage.ae8, %Destroy.facet.loc73_44.1 [concrete = constants.%Destroy.facet.088]
// CHECK:STDOUT:   %Destroy.facet.loc73_44.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.ae8, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.35c) [concrete = constants.%Destroy.facet.088]
// CHECK:STDOUT:   %.loc73_44.3: %Destroy.type = converted constants.%DefaultOptionalStorage.ae8, %Destroy.facet.loc73_44.2 [concrete = constants.%Destroy.facet.088]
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
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.806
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
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.9c5: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.050: %T.as_type.as.OptionalStorage.impl.Get.type.9c5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.edf: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.063: %T.as_type.as.OptionalStorage.impl.Some.type.edf = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f6c: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.d60: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.f96: %T.as_type.as.Iterate.impl.Next.type.d60 = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.1d1: <witness> = lookup_impl_witness %T.8f8, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.8d9: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.1d1, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.3fc: <witness> = lookup_impl_witness %impl.elem0.8d9, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.7e9: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.3fc, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.2a5: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.8f8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.c58: %T.as_type.as.Iterate.impl.NewCursor.type.2a5 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5a1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e63) [concrete]
// CHECK:STDOUT:   %const.924: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.403: type = ptr_type %const.924 [concrete]
// CHECK:STDOUT:   %ptr.6ed: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.307780.2: type = fn_type @ValueType.Op.2 [concrete]
// CHECK:STDOUT:   %ValueType.Op.a975b3.2: %ValueType.Op.type.307780.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.4f3: <witness> = custom_witness (%ValueType.Op.a975b3.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.622: %facet_type.130 = facet_value %ValueType, (%custom_witness.d52, %DestroyImpl.impl_witness.5a1, %custom_witness.4f3) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.ead: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.622> [concrete]
// CHECK:STDOUT:   %pattern_type.9cf: type = pattern_type %Iterate_where.type.ead [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.9cf = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.ead = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.f51: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.cd5: %pattern_type.f51 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.2a0: %pattern_type.f51 = wrapper_binding_pattern r, %r.param_patt.cd5 [symbolic]
// CHECK:STDOUT:   %i.patt.c34: %pattern_type.e09 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.f09: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.3dc: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.f09) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.1cc: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.3dc) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.f4d: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.3dc) [symbolic]
// CHECK:STDOUT:   %.900: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.1cc, %Iterate.facet.3dc [symbolic]
// CHECK:STDOUT:   %impl.elem2.43c: %.900 = impl_witness_access %Iterate.lookup_impl_witness.f09, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.09a: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.f09, element1 [symbolic]
// CHECK:STDOUT:   %as_type.3bb: type = facet_access_type %impl.elem1.09a [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.381: <specific function> = specific_impl_function %impl.elem2.43c, @Iterate.WithSelf.NewCursor(%Iterate.facet.3dc) [symbolic]
// CHECK:STDOUT:   %.297: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.f4d, %Iterate.facet.3dc [symbolic]
// CHECK:STDOUT:   %impl.elem3.806: %.297 = impl_witness_access %Iterate.lookup_impl_witness.f09, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.f4e: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.622) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.162: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.17f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.180, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.622) [concrete]
// CHECK:STDOUT:   %Destroy.facet.fe5: %Destroy.type = facet_value %ValueType, (%custom_witness.d52, %DestroyImpl.impl_witness.5a1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.13d: %Destroy.type = facet_value %DefaultOptionalStorage.f4e, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.17f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.e50: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.622) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.195: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.e50) [concrete]
// CHECK:STDOUT:   %Optional.ab9: type = class_type @Optional, @Optional(%OptionalStorage.facet.195) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.8fe: <specific function> = specific_impl_function %impl.elem3.806, @Iterate.WithSelf.Next(%Iterate.facet.3dc) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4a3: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.195) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.ffa: %Optional.HasValue.type.4a3 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.076: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.195) [concrete]
// CHECK:STDOUT:   %Optional.Get.ab0: %Optional.Get.type.076 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.783: <specific function> = specific_function %Optional.HasValue.ffa, @Optional.HasValue(%OptionalStorage.facet.195) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.1ce: <specific function> = specific_function %Optional.Get.ab0, @Optional.Get(%OptionalStorage.facet.195) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc81 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.bb7: %SubobjectDestroy.type = facet_value %Optional.ab9, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.883: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.bb7) [concrete]
// CHECK:STDOUT:   %Destroy.facet.5cd: %Destroy.type = facet_value %Optional.ab9, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.883) [concrete]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.35d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8b6) [concrete]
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
// CHECK:STDOUT:   %facet_value.bba: %CppRange_where.type.4d3 = facet_value %MutableAndConstRange, (%custom_witness.240, %DestroyImpl.impl_witness.35d, %custom_witness.d52, %DestroyImpl.impl_witness.5a1, %custom_witness.4f3, %custom_witness.240, %DestroyImpl.impl_witness.35d, %custom_witness.0ca, %custom_witness.1f5, %custom_witness.ead, %custom_witness.8cf) [concrete]
// CHECK:STDOUT:   %tuple.type.dab: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.453: %SubobjectDestroy.type = facet_value %tuple.type.dab, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1aa: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.453) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6e6: %Destroy.type = facet_value %tuple.type.dab, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.1aa) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.b3e: <witness> = impl_witness imports.%Iterate.impl_witness_table.162, @T.as_type.as.Iterate.impl(%facet_value.bba) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.5bb: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.bba) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.f1b: %T.as_type.as.Iterate.impl.NewCursor.type.5bb = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.604: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.bba) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.b07: %T.as_type.as.Iterate.impl.Next.type.604 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.cc6: %Iterate_where.type.ead = facet_value %MutableAndConstRange, (%Iterate.impl_witness.b3e) [concrete]
// CHECK:STDOUT:   %r.param_patt.3a6: %pattern_type.fdb = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.403: %pattern_type.fdb = wrapper_binding_pattern r, %r.param_patt.3a6 [concrete]
// CHECK:STDOUT:   %Iterate.facet.043: %Iterate.type = facet_value %MutableAndConstRange, (%Iterate.impl_witness.b3e) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.718: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.043) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.aec: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.043) [concrete]
// CHECK:STDOUT:   %.b60: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.718, %Iterate.facet.043 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.f1b, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.bba) [concrete]
// CHECK:STDOUT:   %.466: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.aec, %Iterate.facet.043 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.b07, @T.as_type.as.Iterate.impl.Next(%facet_value.bba) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.437: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.6e6) [concrete]
// CHECK:STDOUT:   %complete_type.2cb: <witness> = complete_type_witness %tuple.type.dab [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .OverloadADL = %OverloadADL
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.45b: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f6c)]
// CHECK:STDOUT:   %Core.import_ref.578: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.edf) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.063)]
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.ab9: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.9c5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.050)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.45b, %Core.import_ref.578, %Core.import_ref.eb6, %Core.import_ref.ab9, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cfd: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.410) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.990)]
// CHECK:STDOUT:   %Core.import_ref.405: @Optional.%Optional.Get.type (%Optional.Get.type.b0f) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.fb7)]
// CHECK:STDOUT:   %Core.import_ref.14a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.14a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.db0: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.994)]
// CHECK:STDOUT:   %Core.import_ref.7923: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.60a)]
// CHECK:STDOUT:   %Core.import_ref.d59: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.2a5) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.c58)]
// CHECK:STDOUT:   %Core.import_ref.ae3: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.d60) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.f96)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.162 = impl_witness_table (%Core.import_ref.db0, %Core.import_ref.7923, %Core.import_ref.d59, %Core.import_ref.ae3), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %OverloadADL: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .ValueType = %ValueType.decl
// CHECK:STDOUT:     .MutableAndConstRange = %MutableAndConstRange.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ValueType.decl: type = class_decl @ValueType [concrete = constants.%ValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.992: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.92d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.162)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.180 = impl_witness_table (%Core.import_ref.992), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MutableAndConstRange.decl: type = class_decl @MutableAndConstRange [concrete = constants.%MutableAndConstRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc77_17.2: %Iterate_where.type.ead) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc77_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.f09)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc77_83.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.3dc)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.1cc)]
// CHECK:STDOUT:   %.loc81_41.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc81_41.20 (constants.%.900)]
// CHECK:STDOUT:   %impl.elem2.loc81_41.2: @TestIterate.%.loc81_41.20 (%.900) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc81_41.2 (constants.%impl.elem2.43c)]
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.3: <specific function> = specific_impl_function %impl.elem2.loc81_41.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc81_41.3 (constants.%specific_impl_fn.381)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.f4d)]
// CHECK:STDOUT:   %.loc81_41.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc81_41.21 (constants.%.297)]
// CHECK:STDOUT:   %impl.elem3.loc81_41.2: @TestIterate.%.loc81_41.21 (%.297) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc81_41.2 (constants.%impl.elem3.806)]
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.4: <specific function> = specific_impl_function %impl.elem3.loc81_41.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc81_41.4 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc77_83.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.e09 = value_binding_pattern i [concrete = constants.%i.patt.c34]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc77_83.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc81_41.1: @TestIterate.%.loc81_41.20 (%.900) = impl_witness_access constants.%Iterate.lookup_impl_witness.f09, element2 [symbolic = %impl.elem2.loc81_41.2 (constants.%impl.elem2.43c)]
// CHECK:STDOUT:     %bound_method.loc81_41.1: <bound method> = bound_method %r.ref, %impl.elem2.loc81_41.1
// CHECK:STDOUT:     %specific_impl_fn.loc81_41.1: <specific function> = specific_impl_function %impl.elem2.loc81_41.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.3dc) [symbolic = %specific_impl_fn.loc81_41.3 (constants.%specific_impl_fn.381)]
// CHECK:STDOUT:     %bound_method.loc81_41.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc81_41.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.3bb) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.3bb) to %var = call %bound_method.loc81_41.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc81_41.1: @TestIterate.%.loc81_41.21 (%.297) = impl_witness_access constants.%Iterate.lookup_impl_witness.f09, element3 [symbolic = %impl.elem3.loc81_41.2 (constants.%impl.elem3.806)]
// CHECK:STDOUT:     %bound_method.loc81_41.3: <bound method> = bound_method %r.ref, %impl.elem3.loc81_41.1
// CHECK:STDOUT:     %specific_impl_fn.loc81_41.2: <specific function> = specific_impl_function %impl.elem3.loc81_41.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.3dc) [symbolic = %specific_impl_fn.loc81_41.4 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc81_41.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc81_41.2
// CHECK:STDOUT:     %.loc81_41.1: ref %Optional.ab9 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.ab9 to %.loc81_41.1 = call %bound_method.loc81_41.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc81_41.2: ref %Optional.ab9 = temporary %.loc81_41.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc81_41.3: %Optional.HasValue.type.4a3 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.195) [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.4a3 = name_ref HasValue, %.loc81_41.3 [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc81_41.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.195) [concrete = constants.%Optional.HasValue.specific_fn.783]
// CHECK:STDOUT:     %bound_method.loc81_41.5: <bound method> = bound_method %.loc81_41.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc81_41.4: %Optional.ab9 = acquire_value %.loc81_41.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc81_41.5(%.loc81_41.4)
// CHECK:STDOUT:     %.loc81_41.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc81_41.6: bool = converted %Optional.HasValue.call, %.loc81_41.5
// CHECK:STDOUT:     if %.loc81_41.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc81_41.7: %Optional.Get.type.076 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.195) [concrete = constants.%Optional.Get.ab0]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.076 = name_ref Get, %.loc81_41.7 [concrete = constants.%Optional.Get.ab0]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc81_41.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.195) [concrete = constants.%Optional.Get.specific_fn.1ce]
// CHECK:STDOUT:     %bound_method.loc81_41.6: <bound method> = bound_method %.loc81_41.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc81_41.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc81_41.9: %Optional.ab9 = acquire_value %.loc81_41.2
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
// CHECK:STDOUT:     %Destroy.facet.loc81_41.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.5a1) [concrete = constants.%Destroy.facet.fe5]
// CHECK:STDOUT:     %.loc81_41.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc81_41.1 [concrete = constants.%Destroy.facet.fe5]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.5a1) [concrete = constants.%Destroy.facet.fe5]
// CHECK:STDOUT:     %.loc81_41.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc81_41.2 [concrete = constants.%Destroy.facet.fe5]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc81_41.10)
// CHECK:STDOUT:     %Destroy.facet.loc81_41.3: %Destroy.type = facet_value constants.%Optional.ab9, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:     %.loc81_41.14: %Destroy.type = converted constants.%Optional.ab9, %Destroy.facet.loc81_41.3 [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.4: %Destroy.type = facet_value constants.%Optional.ab9, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:     %.loc81_41.15: %Destroy.type = converted constants.%Optional.ab9, %Destroy.facet.loc81_41.4 [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc81_41.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc81_41.5: %Destroy.type = facet_value constants.%Optional.ab9, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:     %.loc81_41.16: %Destroy.type = converted constants.%Optional.ab9, %Destroy.facet.loc81_41.5 [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.6: %Destroy.type = facet_value constants.%Optional.ab9, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:     %.loc81_41.17: %Destroy.type = converted constants.%Optional.ab9, %Destroy.facet.loc81_41.6 [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc81_41.2)
// CHECK:STDOUT:     %.loc81_41.18: %Destroy.type = converted constants.%as_type.3bb, constants.%impl.elem1.09a [symbolic = %impl.elem1 (constants.%impl.elem1.09a)]
// CHECK:STDOUT:     %.loc81_41.19: %Destroy.type = converted constants.%as_type.3bb, constants.%impl.elem1.09a [symbolic = %impl.elem1 (constants.%impl.elem1.09a)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc81(%self.param: ref %Optional.ab9) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc81_41.1: ref %DefaultOptionalStorage.f4e = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc81_41.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.f4e, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.17f) [concrete = constants.%Destroy.facet.13d]
// CHECK:STDOUT:   %.loc81_41.2: %Destroy.type = converted constants.%DefaultOptionalStorage.f4e, %Destroy.facet.loc81_41.1 [concrete = constants.%Destroy.facet.13d]
// CHECK:STDOUT:   %Destroy.facet.loc81_41.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.f4e, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.17f) [concrete = constants.%Destroy.facet.13d]
// CHECK:STDOUT:   %.loc81_41.3: %Destroy.type = converted constants.%DefaultOptionalStorage.f4e, %Destroy.facet.loc81_41.2 [concrete = constants.%Destroy.facet.13d]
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
// CHECK:STDOUT:   %impl.elem2: %.b60 = impl_witness_access constants.%Iterate.impl_witness.b3e, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.f1b]
// CHECK:STDOUT:   %bound_method.loc95_42.1: <bound method> = bound_method %mc.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc95_42.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.bba) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc95_42.2: <bound method> = bound_method %mc.ref, %specific_fn.loc95_42.1
// CHECK:STDOUT:   %var: ref %tuple.type.dab = var_storage invalid
// CHECK:STDOUT:   %.loc95_40.1: %MutableAndConstRange = acquire_value %mc.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.dab to %var = call %bound_method.loc95_42.2(%.loc95_40.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.466 = impl_witness_access constants.%Iterate.impl_witness.b3e, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.b07]
// CHECK:STDOUT:   %bound_method.loc95_42.3: <bound method> = bound_method %mc.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc95_42.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.bba) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc95_42.4: <bound method> = bound_method %mc.ref, %specific_fn.loc95_42.2
// CHECK:STDOUT:   %.loc95_42.1: ref %Optional.ab9 = temporary_storage
// CHECK:STDOUT:   %.loc95_40.2: %MutableAndConstRange = acquire_value %mc.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.ab9 to %.loc95_42.1 = call %bound_method.loc95_42.4(%.loc95_40.2, %var)
// CHECK:STDOUT:   %.loc95_42.2: ref %Optional.ab9 = temporary %.loc95_42.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc95_42.3: %Optional.HasValue.type.4a3 = specific_constant imports.%Core.import_ref.cfd, @Optional(constants.%OptionalStorage.facet.195) [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.4a3 = name_ref HasValue, %.loc95_42.3 [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc95_42.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.195) [concrete = constants.%Optional.HasValue.specific_fn.783]
// CHECK:STDOUT:   %bound_method.loc95_42.5: <bound method> = bound_method %.loc95_42.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc95_42.4: %Optional.ab9 = acquire_value %.loc95_42.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc95_42.5(%.loc95_42.4)
// CHECK:STDOUT:   %.loc95_42.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc95_42.6: bool = converted %Optional.HasValue.call, %.loc95_42.5
// CHECK:STDOUT:   if %.loc95_42.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc95_42.7: %Optional.Get.type.076 = specific_constant imports.%Core.import_ref.405, @Optional(constants.%OptionalStorage.facet.195) [concrete = constants.%Optional.Get.ab0]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.076 = name_ref Get, %.loc95_42.7 [concrete = constants.%Optional.Get.ab0]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc95_42.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.195) [concrete = constants.%Optional.Get.specific_fn.1ce]
// CHECK:STDOUT:   %bound_method.loc95_42.6: <bound method> = bound_method %.loc95_42.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc95_42.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:   %.loc95_42.9: %Optional.ab9 = acquire_value %.loc95_42.2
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
// CHECK:STDOUT:   %Destroy.facet.loc95_42.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.5a1) [concrete = constants.%Destroy.facet.fe5]
// CHECK:STDOUT:   %.loc95_42.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc95_42.1 [concrete = constants.%Destroy.facet.fe5]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.5a1) [concrete = constants.%Destroy.facet.fe5]
// CHECK:STDOUT:   %.loc95_42.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc95_42.2 [concrete = constants.%Destroy.facet.fe5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc95_42.10)
// CHECK:STDOUT:   %Destroy.facet.loc95_42.3: %Destroy.type = facet_value constants.%Optional.ab9, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:   %.loc95_42.14: %Destroy.type = converted constants.%Optional.ab9, %Destroy.facet.loc95_42.3 [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.4: %Destroy.type = facet_value constants.%Optional.ab9, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:   %.loc95_42.15: %Destroy.type = converted constants.%Optional.ab9, %Destroy.facet.loc95_42.4 [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc95_42.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc95_42.5: %Destroy.type = facet_value constants.%Optional.ab9, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:   %.loc95_42.16: %Destroy.type = converted constants.%Optional.ab9, %Destroy.facet.loc95_42.5 [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.6: %Destroy.type = facet_value constants.%Optional.ab9, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:   %.loc95_42.17: %Destroy.type = converted constants.%Optional.ab9, %Destroy.facet.loc95_42.6 [concrete = constants.%Destroy.facet.5cd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc95_42.2)
// CHECK:STDOUT:   %Destroy.facet.loc95_42.7: %Destroy.type = facet_value constants.%tuple.type.dab, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.1aa) [concrete = constants.%Destroy.facet.6e6]
// CHECK:STDOUT:   %.loc95_42.18: %Destroy.type = converted constants.%tuple.type.dab, %Destroy.facet.loc95_42.7 [concrete = constants.%Destroy.facet.6e6]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.8: %Destroy.type = facet_value constants.%tuple.type.dab, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.1aa) [concrete = constants.%Destroy.facet.6e6]
// CHECK:STDOUT:   %.loc95_42.19: %Destroy.type = converted constants.%tuple.type.dab, %Destroy.facet.loc95_42.8 [concrete = constants.%Destroy.facet.6e6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc77_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc77_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc77_83.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.f51
// CHECK:STDOUT:   %r.param_patt.loc77_81.2 => constants.%r.param_patt.cd5
// CHECK:STDOUT:   %r.patt.loc77_81.2 => constants.%r.patt.2a0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.cc6) {
// CHECK:STDOUT:   %R.patt.loc77_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc77_17.1 => constants.%facet_value.cc6
// CHECK:STDOUT:   %R.as_type.loc77_83.1 => constants.%MutableAndConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.fdb
// CHECK:STDOUT:   %r.param_patt.loc77_81.2 => constants.%r.param_patt.3a6
// CHECK:STDOUT:   %r.patt.loc77_81.2 => constants.%r.patt.403
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc77 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.b3e
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.043
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.718
// CHECK:STDOUT:   %.loc81_41.20 => constants.%.b60
// CHECK:STDOUT:   %impl.elem2.loc81_41.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.f1b
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.6e6
// CHECK:STDOUT:   %as_type => constants.%tuple.type.dab
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.2cb
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.aec
// CHECK:STDOUT:   %.loc81_41.21 => constants.%.466
// CHECK:STDOUT:   %impl.elem3.loc81_41.2 => constants.%T.as_type.as.Iterate.impl.Next.b07
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.437
// CHECK:STDOUT: }
// CHECK:STDOUT:
