# Bugs

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

Individual bugs that a daily search of the code found. The owner, `jmann345`,
asked for this on 2026-12-28. Finding is separate from fixing, and from looking
for patterns.

## How this works

1.  **Once a day** an agent searches one area for bugs and adds each one here.
    It fixes nothing, and it does not group them or say what they have in
    common. It takes the area that was searched least recently.
2.  **Every 3 days** the owner gets the list of new bugs, finds the patterns and
    gives the direction. The list comes without suggested patterns.
3.  **After 24 hours without an answer** the session that asked does this in the
    owner's place, writes the patterns and the decision under
    [Pattern reviews](#pattern-reviews), and starts the work by the usual
    [process](/fork/process.md).

**Don't fix an entry on its own.** Wait for the direction. If work that has
started already removes an entry, note that in the entry.

## Entries

One bug each, newest last. Numbers are never used again. Each entry has:

-   **Effect:** what goes wrong for a program.
-   **Evidence:** the program that was run and its output, or "read only".
-   **Where:** file and function.

### BUG-001: A literal converted to `const T` in a template crashes the compiler

-   **Effect:** The compiler crashes in lowering.

-   **Evidence:** The last frames are "Lowering function Convert(Core.IntLiteral
    as Core.ImplicitAs(i32))" and "Lowering call":

    ```carbon
    import Core library "io";
    fn F[template T: type](unused x: T) {
      let b: const T = 6;
      Core.Print(1);
    }
    fn Run() { F(1 as i32); }
    ```

    The same crash comes with `var`, with `(const T, T)`, with a function that
    returns `const T`, with `1.5` for `f64` and with `'a'` for `char`. With
    `const i32` for `const T`, or `T` for `const T`, the program runs.

-   **Where:** `toolchain/check/convert.cpp`, the `PerformAction` functions for
    `ConvertAction` (line 3920) and `ConvertToValueAction` (3975), and
    `PerformTemplateInitialization` (3761). They lack a step that `Convert` has
    (lines 4236 to 4293).

### BUG-002: A `const` tuple, struct, array or pointer rejects valid values

-   **Effect:** Valid programs are rejected.

-   **Evidence:** Each line is an error, "cannot implicitly convert expression
    of type ... to ...", and compiles without the outer `const`:

    ```carbon
    let v: const (i32, i32) = (4, 5);
    var s: const {.a: i32, .b: i32} = {.a = 4, .b = 5};
    var a: const array(i32, 2) = (4, 5);
    // `d` is an object of a class that extends `B`.
    let p: const (B*) = &d;
    ```

    `var c: const C = {.a = 4};` for a class `C` works. A field of type
    `const (i32, i32)` has the same error, and so has
    `let t: const type = (i32, i32);`.

-   **Where:** `toolchain/check/convert.cpp`, `PerformBuiltinConversion`: the
    branches for a tuple (line 2884), a struct (2896), an array (2916) and a
    pointer (3010).

### BUG-003: A pointer converts implicitly to a pointer to an adapter

-   **Effect:** A conversion that needs `as` for values happens silently for
    pointers, if it also adds `const` or reaches a base class.

-   **Evidence:** With `class C { var n: i32; }`, `class A { adapt C; }` and
    `var c: C`, `var p: const A* = &c;` is accepted. `var p: A* = &c;` and
    `let p: const A = c;` are errors. If `D` extends `B` and `A` adapts `B`,
    `var p: A* = &d;` is accepted for a `d` of type `D`, and `var p: A* = &b;`
    is an error for a `b` of type `B`.

-   **Where:** `toolchain/check/convert.cpp`, `PerformBuiltinConversion`, lines
    3008 to 3058.

### BUG-004: `c as C` is rejected for a `const C` variable

-   **Effect:** Code that states a conversion is rejected, and the same code
    without `as` compiles.

-   **Evidence:** With `class C { var n: i32; }`:

    ```carbon
    var c: const C = {.n = 4};
    let v: C = c;       // Accepted, `v.n` is 4.
    let w: C = c as C;  // Error: cannot convert `const C` to `C` with `as`.
    ```

    `*p as C` for a `p` of type `const C*` has the same error. If `c` is a
    `let`, or if `C` has its own `Core.Copy`, `c as C` is accepted.
    `fail_cannot_remove_const` in `toolchain/check/testdata/as/const.carbon`
    rightly expects the error for `&(reference as X)`.

-   **Where:** `toolchain/check/convert.cpp`, `CanRemoveQualifiers` (line 2505).

### BUG-005: `?` is rejected in a function or lambda inside a function

-   **Effect:** Valid programs are rejected, and the message is about something
    else.

-   **Evidence:** This gives "`?` cannot be used inside a pattern, a `case`
    guard, or a binding's type expression":

    ```carbon
    fn Find(id: i32) -> Core.Optional(i32) {
      return Core.Optional(i32).Some(id);
    }
    fn Run() {
      fn L(k: i32) -> Core.Optional(i32) {
        let v: i32 = Find(k)?;
        return Core.Optional(i32).Some(v);
      }
      L(5);
    }
    ```

    So does the same body in `let f: auto = fn (k: i32) -> ... { ... };`. It
    works for `L` at file scope and for a lambda in an `alias` at file scope.

-   **Where:** `toolchain/check/handle_question.cpp`, `CheckQuestionPreflight`,
    lines 313 to 325. It assumes that a function body is region 1.

### BUG-006: `ref` and `var` in a struct pattern reject a struct literal

-   **Effect:** Valid programs are rejected. The same bindings work in a tuple
    pattern.

-   **Evidence:** With `Make` returning an `Object` that can't be copied:

    | Pattern and literal | Result |
    | --- | --- |
    | `let {.a = ref a: i32, .b = ref b: i32} = {.a = x, .b = y};` | "cannot bind durable reference to non-reference value of type `i32`" |
    | `let {.a = var a: Object, .b = b: Object} = {.a = Make(1), .b = Make(2)};` | "cannot copy value of type `Object`" |

    A struct pattern inside a tuple pattern has the same error. With a variable
    `s` instead of the literal, `let {.a = ref a: i32} = s;` works.

-   **Where:** `toolchain/check/pattern_match.cpp`, `MatchContext::DoPreWork`
    for `StructPattern` (lines 2390 to 2410).

### BUG-007: `&c as A*` is rejected for an adapter `A` of the class of `c`

-   **Effect:** An explicit conversion between pointers to compatible types is
    an error.

-   **Evidence:** With `class C { var n: i32; }`, `class A { adapt C; }` and
    `var c: C`, `var p: A* = &c as A*;` is an error, "cannot convert
    expression".

-   **Where:** `toolchain/check/convert.cpp`, `PerformBuiltinConversion`, lines
    3008 to 3058.

### BUG-008: An alias of a namespace has no members in other files

-   **Effect:** A valid program is rejected.

-   **Evidence:** This gives "member name `Scale` not found in `Geometry`":

    ```carbon
    // --- lib.carbon
    library "lib";

    namespace Geometry;
    fn Geometry.Scale() -> i32 { return 10; }

    alias Geo = Geometry;
    // --- main.carbon
    import Core library "io";
    import library "lib";

    fn Run() { Core.Print(Geo.Scale()); }
    ```

    With `Geometry.Scale()` in the same place the call is accepted, and so is
    `Geo.Scale()` in `lib.carbon`. The error also comes in the implementation
    file of `lib`, with `P.Geo.Scale()` for a library of a package `P`, and for
    `alias Q = P;` in a library, where `P` is an imported package. The example
    in
    [Aliases in the 0.1 toolchain](/docs/design/aliases.md#aliases-in-the-01-toolchain)
    has such an alias, and that section says that an alias is exported like any
    other name.

-   **Where:** `toolchain/check/import_ref.cpp`, `TryResolveTypedInst` for
    `Namespace` (line 5237). The scope that it adds has no names and no imported
    scopes.

### BUG-009: A `friend` declaration has no effect in other files

-   **Effect:** A valid program is rejected, also if both classes are in one
    library.

-   **Evidence:** This gives "cannot access private member `Secret` of type
    `Pal`":

    ```carbon
    // --- lib.carbon
    library "lib";

    class Buddy { fn Get() -> i32; }

    class Pal {
      private fn Secret() -> i32 { return 3; }
      friend Buddy;
    }
    // --- lib.impl.carbon
    impl library "lib";

    fn Buddy.Get() -> i32 { return Pal.Secret(); }
    // --- main.carbon
    import Core library "io";
    import library "lib";

    fn Run() { Core.Print(Buddy.Get()); }
    ```

    With everything in one file the program prints 3. The error also comes if
    `Buddy` is in another library that `lib` imports.
    [Friends](/docs/design/classes.md#friends) says that `Buddy` can access all
    members of `Pal`.

-   **Where:** `toolchain/check/import_ref.cpp`, which never sets
    `Class::friend_scopes`. `GetHighestAllowedAccess` in
    `toolchain/check/member_access.cpp` (line 126) reads it.

### BUG-010: A namespace with only private names is exported

-   **Effect:** A valid program is rejected, because a name that should be
    hidden conflicts.

-   **Evidence:** This gives "duplicate name `Details` being declared in the
    same scope", and should print 3:

    ```carbon
    // --- lib.carbon
    library "lib";

    namespace Details;
    private fn Details.Helper() -> i32 { return 1; }

    fn Digest() -> i32 { return Details.Helper(); }
    // --- main.carbon
    import Core library "io";
    import library "lib";

    class Details { var n: i32; }

    fn Run() {
      let d: Details = {.n = 2};
      Core.Print(Digest() + d.n);
    }
    ```

    From a package `P`, `alias D = P.Details;` is accepted.
    [Exporting namespaces](/docs/design/code_and_name_organization/README.md#exporting-namespaces)
    says that a namespace is only exported if it contains at least one public
    name that is not a namespace.

-   **Where:** `toolchain/check/handle_namespace.cpp`, `HandleParseNode` for
    `NamespaceId` (line 32), which always adds the name as public.

### BUG-011: A function with an `extern library` declaration is not exported by its owner

-   **Effect:** A valid program is rejected.

-   **Evidence:** This gives "name `Same` not found":

    ```carbon
    // --- lib.carbon
    library "lib";

    extern library "owner" fn Same(x: i32) -> i32;
    // --- owner.carbon
    library "owner";
    import library "lib";

    extern fn Same(x: i32) -> i32 { return x; }
    // --- main.carbon
    import Core library "io";
    import library "owner";

    fn Run() { Core.Print(Same(3)); }
    ```

    It prints 3 if `main.carbon` also imports `lib`, or if `lib` and its import
    are left out. The error also comes if the implementation file of `owner`
    defines the function. In a package `P`, `P.Same(3)` works.
    [Exporting entities from an API file](/docs/design/code_and_name_organization/README.md#exporting-entities-from-an-api-file)
    says that entities in the API file are public by default.

-   **Where:** `toolchain/check/merge.cpp`, `ReplacePrevInstForMerge` (line
    191). It replaces the imported name, and only `DeclNameStack::AddName` in
    `toolchain/check/decl_name_stack.cpp` adds a name to the exports.

### BUG-012: A generic function cannot have an `extern library` declaration

-   **Effect:** A valid program is rejected.

-   **Evidence:** This gives "semantics TODO:
    `generic redeclaration differs from previous declaration`", and the two
    declarations are the same:

    ```carbon
    // --- lib.carbon
    library "lib";

    extern library "owner" fn Same[T: Core.Copy](x: T) -> T;
    // --- owner.carbon
    library "owner";
    import library "lib";

    extern fn Same[T: Core.Copy](x: T) -> T { return x; }
    // --- main.carbon
    import Core library "io";
    import library "lib";
    import library "owner";

    fn Run() { Core.Print(Same(3 as i32)); }
    ```

    The same program with `fn Same(x: i32) -> i32` prints 3.
    [`extern` and `extern library`](/docs/design/declaring_entities.md#extern-and-extern-library)
    has no exception for generic functions.

-   **Where:** `toolchain/check/generic.cpp`, `FinishGenericRedecl` (line 753).

### BUG-013: An `extern` class is complete in a file that does not import it directly

-   **Effect:** An invalid program is accepted.

-   **Evidence:** This prints 6 and should be an error:

    ```carbon
    // --- type.carbon
    library "type";

    extern class MyType { var x: i32; }
    // --- make.carbon
    library "make";
    import library "type";

    var object: MyType = {.x = 6};
    fn Make() -> MyType* { return &object; }
    // --- main.carbon
    import Core library "io";
    import library "make";

    fn Run() { Core.Print(Make()->x); }
    ```

    [Effect on indirect imports](/docs/design/declaring_entities.md#effect-on-indirect-imports)
    has this case as invalid: `MyType` is incomplete there, because it is
    `extern` and not directly imported.

-   **Where:** `toolchain/check/import_ref.cpp`, `ImportClassDefinition` (line
    2590). It imports the definition also for an `extern` class.

### BUG-014: An `if` between types with two interfaces crashes the compiler in another file

-   **Effect:** The compiler crashes in lowering.

-   **Evidence:** The last frames are "Lowering function F(i32 as I & J)" and
    "Lowering br", after "CHECK failure at ./toolchain/lower/file_context.h:159:
    type_id.has_value(): Should not be called with `None`":

    ```carbon
    // --- lib.carbon
    library "lib";

    interface J;
    interface I {}

    fn F[T: J & I](p: T*) -> T* {
      var q: (if true then T else T)* = p;
      return q;
    }

    interface J {}
    impl i32 as I {}
    impl i32 as J {}
    // --- main.carbon
    import Core library "io";
    import library "lib";

    fn Run() {
      var n: i32 = 14;
      Core.Print(*F(&n));
    }
    ```

    In one file the program prints 14. It also does in two files if `J` is
    defined before `F`, or if `q` has the type `T*`.

-   **Where:** `toolchain/lower/function_context.cpp`, `GetBlockArg` (line 272),
    where the crash is. Where the type gets lost is not known.

### BUG-015: A protected member of an indirect base class is rejected with the name of that class

-   **Effect:** A valid program is rejected.

-   **Evidence:** This gives "cannot access protected member `F` of type `A`":

    ```carbon
    import Core library "io";

    base class A { protected fn F() -> i32 { return 1; } }
    base class B { extend base: A; }
    class C {
      extend base: B;
      fn G() -> i32 { return A.F(); }
    }

    fn Run() { Core.Print(C.G()); }
    ```

    `B.F()`, `C.F()` and `F()` are accepted there, and so is `A.F()` in a class
    that extends `A` directly.
    [Protected access](/docs/design/classes.md#protected-access) gives access to
    members of derived classes.

-   **Where:** `toolchain/check/member_access.cpp`, `GetHighestAllowedAccess`
    (lines 171 to 182), with a TODO for it.

### BUG-016: A comparison of integer constants of different sizes crashes the compiler

-   **Effect:** The compiler crashes in checking.

-   **Evidence:** This stops at an assertion in `APInt`, "Bit widths must be
    same for comparison":

    ```carbon
    import Core library "io";

    fn Run() {
      if ((18446744073709551615 as u64) > 9) { Core.Print(1); }
    }
    ```

    So does `max > 9` for a `let max: u64 = 18446744073709551615;` at file scope
    in an imported library, `18446744073709551615 > 9` without a conversion, and
    `==` and `!=` with the same operands. With a local `let max: u64` the
    program prints 1. `5000000000 as i64` for the left operand works too.

-   **Where:** `toolchain/check/eval.cpp`, `PerformBuiltinIntComparison` (line
    2302). `IntStore` gives a value of more than 64 bits, with its sign, a wider
    `APInt`.

### BUG-017: A package that another package imports can be named through it

-   **Effect:** An invalid program is accepted.

-   **Evidence:** This prints 3, and `P.Q` should not be found:

    ```carbon
    // --- q.carbon
    package Q;

    fn G() -> i32 { return 3; }
    // --- p.carbon
    package P;
    import Q;

    fn F() -> i32 { return Q.G(); }
    // --- main.carbon
    import Core library "io";
    import P;

    alias Hidden = P.Q;

    fn Run() { Core.Print(P.F()); }
    ```

    `P.Q.G()` is an error, "member name `G` not found in `P.Q`".
    [Exporting imported names](/docs/design/code_and_name_organization/README.md#exporting-imported-names)
    says that names in other packages cannot be exported.

-   **Where:** `toolchain/check/import.cpp`, `ImportNameFromOtherPackage` (line
    653). It skips an imported name (line 694), but not an imported package.

### BUG-018: A variable or a `let` cannot be declared in a namespace

-   **Effect:** Valid programs are rejected.

-   **Evidence:** This gives "member name `count` not found in `NS`":

    ```carbon
    import Core library "io";

    namespace NS;
    var NS.count: i32 = 3;

    fn Run() { Core.Print(NS.count); }
    ```

    `let NS.c: i32 = 3;` and `var (NS.c: i32, NS.d: i32) = (3, 4);` have the
    same error. The second one is an example of a valid declaration in
    [Declaring namespace members](/docs/design/code_and_name_organization/README.md#declaring-namespace-members).

-   **Where:** `toolchain/parse/handle_pattern.cpp`. A name with a `.` is read
    as an expression, and `HandleExprPattern` (line 106) reports it.

### BUG-019: A function that returns a tuple or struct with `-> val` returns garbage

-   **Effect:** A wrong value, without an error. It differs between the
    optimization levels.

-   **Evidence:** This must print 3 and 4. It prints 3 and 32764 with
    `--optimize=none`, and two arbitrary numbers with `--optimize=speed`:

    ```carbon
    import Core library "io";
    class R { var p: (i32, i32); fn Get(self) -> val (i32, i32) { return self.p; } }
    fn Run() { var r: R = {.p = (3, 4)}; let q: (i32, i32) = r.Get(); Core.Print(q.0); Core.Print(q.1); }
    ```

    The same comes with `ref self`, with a free function and with an array
    element. With `-> (i32, i32)` the program is right.

-   **Where:** not traced. The function returns the address of a copy on its own
    stack.

### BUG-020: A `-> val` function for a struct with one field crashes the compiler

-   **Effect:** The compiler crashes in lowering, "Lowering function Run".

-   **Evidence:** This must print 1. The assertion is "This should only be
    called with a pointer or pointer vector type":

    ```carbon
    import Core library "io";
    class A { var n: i32; }
    class R { var p: {.o: A}; fn Get(self) -> val {.o: A} { return self.p; } }
    fn Run() { var r: R = {.p = {.o = {.n = 1}}}; Core.Print(r.Get().o.n); }
    ```

    A tuple with one element crashes too.

-   **Where:** not traced.

### BUG-021: A virtual call in a base destructor reaches a destroyed derived object

-   **Effect:** A function runs on fields that are already destroyed.

-   **Evidence:** This must print 7, 9, -7 and 60, because a destructor can't
    call the implementation of a derived class
    ([proposal 1154](/proposals/p001154-destructors.md)). It prints 7, 9, -7 and
    7:

    ```carbon
    import Core library "io";
    class Obj { var id: i32;
      fn Make(id: i32) -> Obj { Core.Print(id); return {.id = id}; }
      impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
      impl as Core.Copy { fn Op(self) -> Obj { Core.Print(self.id + 100); return {.id = self.id + 100}; } } }
    base class L { var n: i32; virtual fn Flush(self) { Core.Print(60); } impl as Core.DestroyImpl { fn Op(ref self) { self.Flush(); } } }
    class F { extend base: L; var buf: Obj; override fn Flush(self) { Core.Print(self.buf.id); } }
    fn Run() { var f: F = {.base = {.n = 1}, .buf = Obj.Make(7)}; Core.Print(9); }
    ```

-   **Where:** not traced.

### BUG-022: `Core.Buf` never destroys its elements

-   **Effect:** A leak.

-   **Evidence:** This must print -101 twice. It prints 1, 101, 101, 9 and -1:

    ```carbon
    import Core library "io";
    class Obj { var id: i32;
      fn Make(id: i32) -> Obj { Core.Print(id); return {.id = id}; }
      impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
      impl as Core.Copy { fn Op(self) -> Obj { Core.Print(self.id + 100); return {.id = self.id + 100}; } } }
    fn Run() { var b: Core.Buf(Obj) = Core.Buf(Obj).Make(2, Obj.Make(1)); Core.Print(9); }
    ```

    `docs/design/slices.md` names this limit. The invariant in
    [ownership](/docs/design/ownership.md) doesn't allow it, and no known
    failure records it.

-   **Where:** `core/prelude`, `Buf`.

### BUG-023: A returned local object is not diagnosed behind an adapter

-   **Effect:** A program that uses an object after its destruction compiles.
    The direct form `return o;` is an error.

-   **Evidence:** This prints 1, -1 and 1 with `--optimize=none`, and an
    arbitrary number at the end with `--optimize=speed`:

    ```carbon
    import Core library "io";
    class Obj { var id: i32;
      fn Make(id: i32) -> Obj { Core.Print(id); return {.id = id}; }
      impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
      impl as Core.Copy { fn Op(self) -> Obj { Core.Print(self.id + 100); return {.id = self.id + 100}; } } }
    class Ad { adapt Obj; }
    fn F() -> val Ad { var o: Obj = Obj.Make(1); return o as Ad; }
    fn Run() { let a: Ad = F(); Core.Print((a as Obj).id); }
    ```

-   **Where:** `DiagnoseDanglingValueReturn` in `toolchain/check` (read only).

### BUG-024: `var` in a struct pattern makes an extra copy

-   **Effect:** The object is copied, and copied and original are both
    destroyed. The tuple pattern makes no copy.

-   **Evidence:** This must print 1, 1 and -1. It prints 1, 101, 101, -1 and
    -101:

    ```carbon
    import Core library "io";
    class Obj { var id: i32;
      fn Make(id: i32) -> Obj { Core.Print(id); return {.id = id}; }
      impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
      impl as Core.Copy { fn Op(self) -> Obj { Core.Print(self.id + 100); return {.id = self.id + 100}; } } }
    fn Run() { let {.n = var y: Obj, .k = z: i32} = {.n = Obj.Make(1), .k = 3}; Core.Print(y.id); }
    ```

    BUG-006 has the error for a type that can't be copied.

-   **Where:** `toolchain/check/pattern_match.cpp`, `MatchContext::DoPreWork`
    for `StructPattern` (read only).

### BUG-025: A template can't use `returned var` with a generic class of its parameter

-   **Effect:** A valid program is rejected. The checked generic works.

-   **Evidence:** This must print 3. The error is "type `Bz(T)` of
    `returned var` does not match return type of enclosing function":

    ```carbon
    import Core library "io";
    class Bz(T: type) { var a: T; }
    fn F[template T: type](x: T) -> Bz(T) { returned var r: Bz(T) = {.a = x}; return var; }
    fn Run() { let o: Bz(i32) = F(3 as i32); Core.Print(o.a); }
    ```

-   **Where:** not traced.

### BUG-026: `x != x` is false at run time for a NaN

-   **Effect:** `!=` gives another result at run time than during compilation
    and in C++, so the usual test for a NaN never finds one.

-   **Evidence:** This must print 1 and 1. It prints 0 and 1, at `none` and
    `speed`. The second line is the same comparison of constants:

    ```carbon
    import Core library "io";
    fn Bit(b: bool) -> i32 { if (b) { return 1; } return 0; }
    fn Run() {
      var zero: f64 = 0.0;
      let nan: f64 = zero / zero;
      Core.Print(Bit(nan != nan));
      Core.Print(Bit((0.0 as f64) / (0.0 as f64) != (0.0 as f64) / (0.0 as f64)));
    }
    ```

    `nan != 1.0` is false too, and so is `!=` for `f32`. A C++ function that
    returns `x != y` gives 1 for the same `nan`.
    [Floating-point types](/docs/design/expressions/arithmetic.md#floating-point-types)
    "have IEEE 754 semantics", where a NaN is unequal to everything. The page on
    comparisons only says that an implementation of `EqWith` can return `false`
    from both functions for a NaN.

-   **Where:** `toolchain/lower/handle_call.cpp`, `GetBuiltinFCmpPredicate`
    (line 64).

### BUG-027: A negative floating-point literal converts to a wrong integer

-   **Effect:** `unsafe as` gives a large positive number for `i64` and
    `Core.IntLiteral`, and an error for `i32`.

-   **Evidence:** This must print 1. It prints 0, and `n` is about 4.6 * 10^17:

    ```carbon
    import Core library "io";
    fn Bit(b: bool) -> i32 { if (b) { return 1; } return 0; }
    fn Run() {
      let n: i64 = -3.5 unsafe as i64;
      Core.Print(Bit(n == -3));
    }
    ```

    `-3.5 unsafe as i32` is the error "floating-point value -35*10^-1 too large
    for integer type `i32`", as are `-0.5`, `-20.0` and `-1.0e3`. `3.5 unsafe as
    i32` is 3 and `(-3.5 as f64) unsafe as i32` is -3.

-   **Where:** `toolchain/check/eval.cpp`, `EstimateRealLiteralBitWidth` (line
    1777) and `ConvertRealLiteralToInt` (1825).

### BUG-028: A negative integer constant does not convert to an unsigned type

-   **Effect:** Valid programs are rejected, such as a mask `^4` for a `u32`.

-   **Evidence:** This must print 3. The error is "negative integer value -5
    converted to unsigned type `u32`":

    ```carbon
    import Core library "io";
    fn Run() {
      var a: u32 = 7;
      var b: u32 = a & ^4;
      Core.Print(b as i32);
    }
    ```

    `var a: u32 = ^0;` and `(-1 as u8) as i32` have the same error. All three
    are examples in
    [Numeric types](/docs/design/expressions/implicit_conversions.md#numeric-types):
    "a negative integer constant `k` can be implicitly converted to the type
    `uN` if the value `k` + 2^N can be exactly represented".

-   **Where:** `toolchain/check/eval.cpp`, `PerformCheckedIntConvert` (line
    1555).

### BUG-029: A shift by a wider integer has the type of the shift count

-   **Effect:** The value has the wrong type, so it is not cut to the width of
    the first operand, and assigning it to a variable of that type is an error.

-   **Evidence:** `a << b` must be an `i8`, whose value here is -128. This
    prints 128:

    ```carbon
    import Core library "io";
    fn Run() {
      let a: i8 = 1;
      let b: i32 = 7;
      Core.Print((a << b) as i32);
    }
    ```

    `let c: i8 = a << b;` is the error "cannot implicitly convert expression of
    type `i32` to `i8`". The same goes for `>>`, and for a `u8` shifted by a
    `u32`. A `u8` shifted by an `i32` stays a `u8`.
    [Integer types](/docs/design/expressions/bitwise.md#integer-types): "The
    result type is the converted type of the first operand."

-   **Where:** `core/prelude/types/int.carbon`, `T as LeftShiftWith(Int(N))`
    (line 318) and `T as RightShiftWith(Int(N))` (323), and
    `core/prelude/types/uint.carbon` (380 and 385).

### BUG-030: An integer constant can be shifted by a variable

-   **Effect:** An invalid program is accepted. The result has the type of the
    shift count.

-   **Evidence:** This must be an error. It prints 16:

    ```carbon
    import Core library "io";
    fn Run() {
      var n: i32 = 4;
      Core.Print(1 << n);
    }
    ```

    `8 >> n` is accepted too.
    [Integer constants](/docs/design/expressions/bitwise.md#integer-constants):
    "`1 << n` is invalid if `n` is an integer variable because we don't know
    what type to use to compute the result".

-   **Where:** `core/prelude/types/int.carbon`, `T as LeftShiftWith(Int(N))`
    (line 318) and `T as RightShiftWith(Int(N))` (323).

### BUG-031: Floating-point constants cannot be compared with each other

-   **Effect:** Valid programs are rejected.

-   **Evidence:** This must print 1. The error is "cannot access member of
    interface `Core.OrderedWith(Core.FloatLiteral)` in type `Core.FloatLiteral`
    that does not implement that interface":

    ```carbon
    import Core library "io";
    fn Bit(b: bool) -> i32 { if (b) { return 1; } return 0; }
    fn Run() { Core.Print(Bit(1.5 < 2.5)); }
    ```

    `1.5 == 1.5` and `1 < 2.5` have such an error too, and `1 < 2` works.
    [Comparisons with constants](/docs/design/expressions/comparison_operators.md#comparisons-with-constants):
    "Any two constants can be compared, even if there is no type that can
    represent both."

-   **Where:** `core/prelude/types/float_literal.carbon` has no such `impl`.

### BUG-032: A `bool` does not convert to an integer with `as`

-   **Effect:** Valid programs are rejected.

-   **Evidence:** This must print 1. The error is "cannot convert expression of
    type `bool` to `i32` with `as`":

    ```carbon
    import Core library "io";
    fn Run() {
      let b: bool = true;
      Core.Print(b as i32);
    }
    ```

    `b as u8` has the same error.
    [Data types](/docs/design/expressions/as_expressions.md#data-types) lists
    "`bool` -> `iN` or `uN`. `false` converts to `0` and `true` converts to `1`
    (or to `-1` for `i1`)" among the conversions of `as`.

-   **Where:** `core/prelude/types/bool.carbon` has no such `impl`.

### BUG-033: `as` accepts an integer conversion that loses the value

-   **Effect:** An invalid program is accepted and silently changes the value.

-   **Evidence:** This must be an error. It prints 44:

    ```carbon
    import Core library "io";
    fn Run() {
      var x: i32 = 300;
      Core.Print((x as i8) as i32);
    }
    ```

    An `i32` of -1 converts to `u32` too.
    [Data types](/docs/design/expressions/as_expressions.md#data-types): "Lossy
    conversions between `iN` or `uN` and `iM` or `uM` are not supported with
    `as`". Programs of the conformance suite use such conversions.

-   **Where:** `core/prelude/types/int.carbon`, `Int(From) as As(Int(To))` (line
    70).

### BUG-034: A third library can specialize a `final impl` of a class

-   **Effect:** An `impl` that can never be valid is accepted, and a direct call
    and a checked generic then use different functions for the same type.

-   **Evidence:** The `impl` in `third` must be an error. The program compiles
    and prints 2 and 1:

    ```carbon
    // iface.carbon
    library "iface";
    interface I(T: type) { let R: type; fn Get() -> i32; }

    // owner.carbon
    library "owner";
    import library "iface";
    class C {}
    final impl forall [T: type] C as I(T) where .R = i32 {
      fn Get() -> i32 { return 1; }
    }

    // third.carbon
    library "third";
    import library "iface";
    import library "owner";
    class L {}
    impl C as I(L) where .R = bool { fn Get() -> i32 { return 2; } }

    // main.carbon
    import Core library "io";
    import library "iface";
    import library "owner";
    import library "third";
    fn Checked(generic T: type) -> i32 { return C.(I(T).Get)(); }
    fn Run() {
      Core.Print(C.(I(L).Get)());
      Core.Print(Checked(L));
    }
    ```

    The error "`impl` will never be used" comes if all is in one file, if
    `iface` has the `final impl`, or if the file of the second `impl` also calls
    `C.(I(L).Get)()`.
    [`final` impl declarations](/docs/design/generics/details.md#final-impl-declarations)
    calls such an `impl` illegal, and a `final impl`
    [may be in the library of the root of the `Self` type](/docs/design/generics/details.md#libraries-that-can-contain-a-final-impl).

-   **Where:** `toolchain/check/impl_validation.cpp`,
    `ImportFinalImplsWithImplInFile` (line 425).

### BUG-035: The place of a `match_first` block changes which `impl` is used

-   **Effect:** The order of unrelated declarations decides which function runs.

-   **Evidence:** This must print 1. It prints 2:

    ```carbon
    import Core library "io";
    interface I { fn Get() -> i32; }
    impl forall [T: type] T* as I { fn Get() -> i32 { return 2; } }
    match_first {
      impl forall [T: type] T as I { fn Get() -> i32 { return 1; } }
      impl i32* as I { fn Get() -> i32 { return 3; } }
    }
    fn Run() { Core.Print((i32*).(I.Get)()); }
    ```

    It prints 1 if the `impl` for `T*` is after the block.
    [Prioritization rule](/docs/design/generics/details.md#prioritization-rule):
    "The compiler first picks the `impl` declaration with the type structure
    most favored for the query, and then picks the highest priority (earliest)
    matching `impl` declaration in the same prioritization block." The favored
    one is `i32*`, and the earliest in its block is `T`.

-   **Where:** `toolchain/check/impl_lookup.cpp`,
    `CollectCandidateImplsForQuery`, `compare` (line 1294).

### BUG-036: A parameter of an interface cannot have a default

-   **Effect:** Valid programs are rejected. The declaration `Right: type = i32`
    is accepted, but the default is never used.

-   **Evidence:** This must print 7. The error is "0 arguments passed to generic
    interface expecting 1 argument", for both uses of `Plus()`:

    ```carbon
    import Core library "io";
    interface Plus(Right: type = i32) { fn Do(self, right: Right) -> i32; }
    impl i32 as Plus() {
      fn Do(self, right: i32) -> i32 { return self + right; }
    }
    fn Run() { Core.Print((3 as i32).(Plus().Do)(4)); }
    ```

    With `Right: type = Self`, the example of
    [Interface defaults](/docs/design/generics/details.md#interface-defaults),
    there is also the error "name `Self` not found".

-   **Where:** not traced.

### BUG-037: A function of an interface cannot be called through the interface

-   **Effect:** Valid programs are rejected.

-   **Evidence:** This must print 4 and 45. The error is "value of type
    `<associated entity in P>` is not callable", for both calls:

    ```carbon
    import Core library "io";
    interface P { fn One(self) -> i32; fn Two(a: Self, b: Self) -> i32; }
    class C { var n: i32; }
    impl C as P {
      fn One(self) -> i32 { return self.n; }
      fn Two(a: C, b: C) -> i32 { return a.n * 10 + b.n; }
    }
    fn Run() {
      let c: C = {.n = 4};
      let d: C = {.n = 5};
      Core.Print(P.One(c));
      Core.Print(P.Two(c, d));
    }
    ```

    [Associated functions](/docs/design/generics/details.md#associated-functions):
    "An associated function of an interface `I` is callable, and in a call to
    it, the `Self` parameter is treated as a generic parameter that can be
    deduced." `(C as P).One(d)` in the same program has no error.

-   **Where:** not traced.

### BUG-038: A name of a common base interface is ambiguous in `X & Y`

-   **Effect:** Valid programs are rejected.

-   **Evidence:** This must print 8. The error is "ambiguous use of name `Id`
    found in multiple extended scopes":

    ```carbon
    import Core library "io";
    interface B { fn Id(self) -> i32; }
    interface X { extend require impls B; }
    interface Y { extend require impls B; }
    impl i32 as B { fn Id(self) -> i32 { return self; } }
    impl i32 as X {}
    impl i32 as Y {}
    fn F[T: X & Y](x: T) -> i32 { return x.Id(); }
    fn Run() { Core.Print(F(8 as i32)); }
    ```

    `x.(B.Id)()` works, and so does `x.Id()` for `T: X`.
    [Combining interfaces](/docs/design/generics/details.md#combining-interfaces-by-anding-facet-types):
    "given two interface extensions of a common base interface, the combination
    should not conflict on any names in the common base."

-   **Where:** `toolchain/check/name_lookup.cpp`, at the diagnostic
    `NameAmbiguousDueToExtend` (line 697).

### BUG-039: The constraints of a parameterized type are not implied

-   **Effect:** Valid programs are rejected.

-   **Evidence:** This must print 4. The error is "cannot convert type `K` into
    type implementing `Hashable`", at `Map(K)`:

    ```carbon
    import Core library "io";
    interface Hashable { fn Hash(self) -> i32; }
    impl i32 as Hashable { fn Hash(self) -> i32 { return self + 1; } }
    class Map(K: Hashable) { var k: K; }
    fn Look[K: type](m: Map(K)*) -> i32 { return m->k.(Hashable.Hash)(); }
    fn Run() { var m: Map(i32) = {.k = 3}; Core.Print(Look(&m)); }
    ```

    It prints 4 with `[K: Hashable]`.
    [Implied constraints](/docs/design/generics/details.md#implied-constraints)
    has such a function: "Carbon will accept the definition and infer the needed
    constraints on the checked facet parameter."

-   **Where:** not traced.

### BUG-040: A `var` parameter of an `impl` function can have another type

-   **Effect:** An invalid program is accepted.

-   **Evidence:** This must be an error. It prints 5:

    ```carbon
    import Core library "io";
    interface I { fn F(self, var x: i32); }
    class C {}
    impl C as I { fn F(self, var x: i64) { x += 1; Core.Print(x as i32); } }
    fn Run() { let c: C = {}; c.(I.F)(4); }
    ```

    [`impl` members vs `interface` members](/docs/design/generics/details.md#impl-members-vs-interface-members):
    "It is an error if a thunk is needed to wrap a function declaration with a
    `var` parameter, because otherwise a copy would always be performed when
    initializing the parameter."

-   **Where:** `toolchain/check/thunk.cpp` (read only).

### BUG-041: An `impl` of an interface inside another interface crashes the compiler

-   **Effect:** The compiler crashes in the check phase.

-   **Evidence:** "CHECK failure at toolchain/check/generic.cpp:625 [...] Have
    non-empty eval block", while "Checking ImplDefinitionStart":

    ```carbon
    interface P(T: type) { interface Key { fn Get() -> i32; } }
    class Item {}
    impl Item as P(i32).Key { fn Get() -> i32 { return 3; } }
    fn Run() {}
    ```

    It crashes without the parameter `T` and with an empty `Key` too. Without
    the `impl` it compiles. With `class P(T: type)` the program works.

-   **Where:** `toolchain/check/generic.cpp`, `BuildGeneric` (line 625).

### BUG-042: The compiler crashes after the error for a member of an incomplete class

-   **Effect:** The compiler crashes instead of ending with the error. The
    program is invalid.

-   **Evidence:** After "member access into incomplete class `Outer(T*)`" comes
    "CHECK failure at toolchain/sem_ir/generic.cpp:107 [...] Queried
    generic_inst_in_def0":

    ```carbon
    class Outer(T: type) {
      interface Key { fn Use[V: Outer(T*).Key](v: V); }
    }
    fn Run() {}
    ```

    With `Outer(T).Key` there is only the error.

-   **Where:** `toolchain/sem_ir/generic.cpp`, `GetConstantInSpecific` (line 107).

### BUG-043: Assigning to an array of C++ objects that cannot be moved never destroys the old ones

-   **Effect:** The new elements are built over the live ones, whose destructors
    never run.

-   **Evidence:** This must be an error. It prints `new1 new2 new3 new4 live4`
    and then `end4 end3 live2`, at `none` and `speed`:

    ```carbon
    import Core library "io";
    import Cpp inline '''c++
    #include <cstdio>
    inline int live = 0;
    struct Object {
      int n;
      explicit Object(int n) : n(n) { std::printf("new%d ", n); ++live; }
      Object(const Object&) = delete;
      ~Object() { std::printf("end%d ", n); --live; }
    };
    inline void Line() { std::printf("live%d\\n", live); }
    ''';
    fn Replace() {
      var a: array(Cpp.Object, 2) = (Cpp.Object.Object(1), Cpp.Object.Object(2));
      a = (Cpp.Object.Object(3), Cpp.Object.Object(4));
      Cpp.Line();
    }
    fn Run() { Replace(); Cpp.Line(); }
    ```

    [Changes to existing programs](/docs/design/moves.md#changes-to-existing-programs):
    "If neither byte transfer nor construction from an xvalue is available, the
    enclosing class loses direct replacement." The page also says that the error
    is not there yet. By the [ownership rules](/docs/design/ownership.md#overview)
    "each object that was initialized is destroyed exactly once".

-   **Where:** `toolchain/check/handle_operator.cpp`, `GetDestroyOldValue` (line
    315).

### BUG-044: Assigning an object of a class that is only declared crashes the compiler

-   **Effect:** The compiler crashes instead of ending with an error. The
    program is invalid.

-   **Evidence:** "CHECK failure at toolchain/check/convert.cpp:4350:
    !target.is_initializer(): Initialization of incomplete types is expected to
    be caught elsewhere.":

    ```carbon
    class J;
    fn F(p: J*) { *p = *p; }
    fn Run() {}
    ```

    A generic `class J(T: type);` and a `p: J(T)*` crash in the same way, also
    if the definition of `J` comes after `F`. With the definition before `F` it
    compiles.

-   **Where:** `toolchain/check/convert.cpp`, at the check for a complete target
    type (line 4350).

## Areas searched

| Date | Area | Entries |
| ---- | ---- | ------- |
| 2026-12-28 | Lifetime and category of expressions: `convert.cpp`, `control_flow.cpp`, `pattern_match.cpp`, `scope_stack.h`, `action.cpp` and `handle_question.cpp` in `toolchain/check` | BUG-001 to BUG-007 |
| 2026-12-29 | Names and imports across files: `import.cpp`, `import_ref.cpp`, `name_lookup.cpp`, `member_access.cpp` and `merge.cpp` in `toolchain/check` | BUG-008 to BUG-018 |
| 2026-12-29 | Not a search: the ownership report of that day, with programs for leaks, double destruction, lost values and crashes | BUG-019 to BUG-025 |
| 2026-12-30 | Generics, impl lookup and constant evaluation: `impl_lookup.cpp`, `impl_validation.cpp`, `impl.cpp`, `deduce.cpp`, `type_structure.cpp` and `eval.cpp` in `toolchain/check`, calls of builtins in `toolchain/lower/handle_call.cpp`, and the number types in `core/prelude`. BUG-041 to BUG-044 came from reviews (#644, #663 and #672) | BUG-026 to BUG-044 |

## Pattern reviews

None yet. The first one is due on 2026-12-31.
