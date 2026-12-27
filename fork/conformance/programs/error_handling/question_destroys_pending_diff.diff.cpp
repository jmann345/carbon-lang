// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// The C++ version of question_destroys_pending_diff.carbon: `Find` throws where
// the Carbon version returns early, and the caller of each function catches.

#include <cstdio>

struct Failure {};

struct Object {
  explicit Object(int id) : id(id) { std::printf("%d\n", id); }
  Object(const Object&) = delete;
  Object(Object&& other) = delete;
  auto operator=(Object&& other) -> Object& = default;
  ~Object() { std::printf("%d\n", -id); }
  auto Get(int k) const -> int { return k; }
  auto operator+(int k) const -> int { return k; }

  int id;
};

static auto Make(int id) -> Object { return Object(id); }

static auto Find(int id) -> int {
  if (id > 3) {
    return id;
  }
  throw Failure();
}

// Braced initializer clauses are evaluated left to right. Keep references
// so the objects are temporaries of the enclosing expression.
struct UseArgs {
  const Object& a;
  const Object& b;
  int k;
};
struct UseVarArgs {
  const Object& a;
  int k;
};
static auto Use(const UseArgs& args) -> int { return args.k; }
static auto UseVar(const UseVarArgs& args) -> int { return args.k; }

struct Inner {
  Object object;
  int k;
};
struct Record {
  Object first;
  Inner inner;
  Object last;
};
struct Base {
  Object object;
};
struct Derived : Base {
  int k;
};

struct UseClassArgs {
  const Inner& x;
  const Object& y;
  int k;
};
static auto UseClass(const UseClassArgs&) -> void {}
static auto VarMid(const UseArgs&) -> void {}
static auto Read(const UseVarArgs& args) -> int { return args.k; }

static auto Arguments(int id) -> void { Use({Make(1), Make(2), Find(id)}); }
static auto NestedCalls(int id) -> void {
  Use({Make(1), Make(2), UseVar({Make(3), Find(id)})});
}
static auto ClassArg(int id) -> void {
  UseClass({Inner{Make(1), 5}, Make(2), Find(id)});
}
static auto ScalarField(int id, int n) -> void {
  UseClass({Inner{Make(1), n}, Make(2), Find(id)});
}
static auto VarArg(int id) -> void {
  // Keep the middle object a separate temporary, as for UseVar.
  VarMid({Make(1), Make(2), Read({Make(3), Find(id)})});
}
static auto Operand(int id) -> void {
  // Explicit member calls evaluate the receiver before the argument.
  (void)Make(1).operator+(Make(2).Get(Find(id)));
}
static auto Variable(int id) -> void {
  [[maybe_unused]] Object a = Make(1);
  [[maybe_unused]] Object b = Make(Find(id));
}
static auto Fields(int id) -> void {
  [[maybe_unused]] Record record = {Make(1), {Make(2), Find(id)}, Make(3)};
}
static auto BasePart(int id) -> void {
  [[maybe_unused]] Derived derived = {{Make(1)}, Find(id)};
}
static auto Elements(int id) -> void {
  [[maybe_unused]] Object objects[2] = {Make(1), Make(Find(id))};
}
static auto Arm(int id) -> void {
  Use({Make(1), Make(2), id < 9 ? UseVar({Make(3), Find(id)}) : 0});
}
static auto Assigned(int id) -> void {
  Inner inner = {Make(1), 0};
  inner = Inner{Make(2), Find(id)};
}
static auto Result(int id) -> void {
  [[maybe_unused]] Inner result = {Make(1), Find(id)};
}
static auto CallInResult(int id) -> void {
  [[maybe_unused]] Inner result = {Make(1), Use({Make(2), Make(3), Find(id)})};
}
static auto MethodInResult(int id) -> void {
  [[maybe_unused]] Inner result = {Make(1), Make(2).Get(Find(id))};
}

static auto Try(auto (*function)(int)->void, int id) -> void {
  try {
    function(id);
  } catch (const Failure&) {
  }
}

// The caller of a function with a result gets another one if it fails.
static auto TryResult(auto (*function)(int)->void, int id) -> void {
  try {
    function(id);
  } catch (const Failure&) {
    Make(9);
  }
}

static auto Common(int id) -> void {
  std::printf("100\n");
  Try(Arguments, id);
  std::printf("101\n");
  Try(Variable, id);
  std::printf("102\n");
  Try(Fields, id);
  std::printf("103\n");
  Try(BasePart, id);
  std::printf("104\n");
  Try(Elements, id);
  std::printf("105\n");
  Try(Arm, id);
  std::printf("106\n");
  TryResult(Result, id);
  std::printf("107\n");
  TryResult(CallInResult, id);
  std::printf("108\n");
  TryResult(MethodInResult, id);
  std::printf("109\n");
  Try(NestedCalls, id);
  std::printf("110\n");
  Try(Operand, id);
  std::printf("112\n");
  Try(ClassArg, id);
  // UseArgs already takes its first object by const reference.
  std::printf("113\n");
  Try(Arguments, id);
  std::printf("114\n");
  Try(VarArg, id);
  std::printf("115\n");
  Try([](int input) { ScalarField(input, 5); }, id);
}

auto main() -> int {
  Common(5);
  Common(2);
  std::printf("111\n");
  Try(Assigned, 2);
  return 0;
}
