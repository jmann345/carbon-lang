<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Gap analysis: this fork vs the official 0.1 milestone

Baseline status against `docs/project/milestones.md#milestone-01`. Bullet text
in column 1 is parsed by `fork/conformance/runner.py` and must never change
without updating conformance program headers. Keep evidence cells to 1 to 2
concise sentences.

## Scoreboard

**20 DONE / 35 PARTIAL / 1 MISSING / 0 DESIGN-ONLY** across 56 milestone
bullets. The conformance suite has 328 programs: 260 pass, 65 are known failures
and 3 are skipped. The table in
[conformance/README.md](/fork/conformance/README.md) marks each known failure. A
bullet with a known failure fails, and it is not `DONE` here (`runner.py
--self-test` checks that): 25 bullets pass, 28 fail and 3 have only skipped
programs.

Until 2026-12-22 this page said 37 DONE, and the scoreboard had no failure,
because the gate accepted none. 41 ordinary programs, written from the design
pages by agents that did not know the suite, then found 67 defects. Reviews of
the fixes, and programs written to break them, found more on the same day.

## Per-bullet status

| 0.1 milestone bullet | Status | Evidence |
| --- | --- | --- |
| Code organization: Packages | DONE | Full package model checked and tested (~29 golden tests in `toolchain/check/testdata/packages/` plus 3 conformance programs). |
| Code organization: Libraries | DONE | Named libraries, api/impl pairing, `export`, and `export import` checked and tested across multi-unit conformance programs. |
| Code organization: Implementation files | PARTIAL | api/impl pairing and implicit imports work; residual driver gap `W-003` (`carbon link` does not yet link `core/io.impl.carbon`). Known failures: `code_org/impl_files_impl_defined_fn`. |
| Code organization: Importing | DONE | Lazy cross-IR import (`check/import_ref.cpp`), cycle diagnostics, `import Cpp`, and inline imports tested end to end. |
| Code organization: Namespaces | DONE | Nesting, aliasing, shadowing, cross-import merging, and conflict diagnostics tested across 23 goldens and conformance programs. |
| Type system: User-defined types (classes) | PARTIAL | Classes, fields, methods, `adapt`, `abstract`/`base`/`final`, access control, and adapter destruction (`F-016`) implemented; residual `W-126` (declared `Destroy` field cleanup) and `W-199` (`const` destruction). Known failures: `types/assign_from_own_elements`, `types/class_assign_destroys_old_value`, `types/class_method_var_self`, `types/const_variable_from_literal`. |
| Type system: C++ interop — importing C++ types / exporting Carbon types | PARTIAL | Classes, enums, unions, and templates import and Carbon classes export (including symbolic Carbon class args under `F-021`); struct/tuple template args (`W-300`) and several export cases remain `fail_todo`. |
| Type system: Single inheritance | PARTIAL | `base class`/`extend base`, derived-to-base conversion, and shadowing tested across ~19 inheritance goldens and conformance programs. Known failures: `types/derived_literal_argument`. |
| Type system: Virtual dispatch | PARTIAL | Vtables, override checks, and thunks lowered to `llvm.load.relative.i32` and verified by differential conformance tests. Known failures: `types/abstract_base_concrete_class`. |
| Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | PARTIAL | Single-base Carbon-extends-C++ and C++-derives-Carbon work with thunks; a C++ class converts to any unambiguous base, non-virtual (PR 145, F-031) or virtual on a public path (PR 153, F-032). A Carbon class deriving from a C++ class with a virtual base, and abstract non-virtual-dtor export, remain (`W-046`). |
| Type system: Operator overloading | PARTIAL | All operators route through Core interfaces (`check/operator.h`, `core/prelude/operators`), verified with goldens and differential tests. Known failures: `types/operator_compound_assign_default`. |
| Type system: C++ interop — synthesizing Carbon overloads for imported C++ types | PARTIAL | Broad C++ operator import including spaceship rewrites and synthesized Copy/Destroy/As/Eq/Ordered/Iterate impls; `a = b` calls an imported C++ `operator=` in concrete code (#105), and a checked generic constrained by `Core.Assign` or `Core.AssignWith(U)` accepts a C++ class and calls the `operator=` that C++ selects for a `const` value right operand, the copy assignment of a class with the usual ones (#114); a template decides an assignment with template-dependent operands per specific and calls the same `operator=` concrete code does (#120); a checked generic without that constraint still assigns a C++ class directly. |
| Type system: C++ interop — exporting Carbon operator overloads into C++ | PARTIAL | The ten binary operators, the six comparisons, the ten compound assignments, the unary `-`, `~`, `++` and `--`, and `[]` export as C++ member operators (F-035, F-037 to F-040); postfix `++` and `--`, a reference-returning `[]`, non-member operators, and default members such as `!=` remain (`W-054`). |
| Type system: Sum types (discriminated unions) | PARTIAL | `choice` types with payloads work (generics, `Core.Copy` and exhaustiveness included), but the toolchain accepts only scalars and pointers as payloads. Known failures: `types/choice_array_index`, `types/choice_payload_tuple_and_str`, `types/choice_pointer_to_self`. |
| Type system: Unions (un-discriminated) + C++ union mapping | DONE | Native `union` (`F-007`) and bidirectional C++ `TagTypeKind::Union` mapping pass 4/4 conformance programs; generic unions (`W-088`) and choice/C++ fields (`W-086`, `W-087`) remain gated. |
| Generics: generic functions and types | PARTIAL | Definition-checked generic classes/functions/methods with monomorphizing lowering verified across goldens and conformance tests. Known failures: `generics/generic_class_literal_field_call`, `generics/generic_class_method_literal`, `generics/generic_returned_var`. |
| Generics: Checked generics | PARTIAL | Interfaces, `forall`/blanket/`final` impls, witness tables, associated constants, `where` rewrites, named constraints, and `match_first` tested across ~227 goldens. Known failures: `generics/call_interface`, `generics/for_over_generic_array`, `generics/interface_default_let`, `generics/interface_requires_interface`, `generics/where_impls_ordered`. |
| Generics: Definition-checked variadics | PARTIAL | Single-pack and heterogeneous-pack functions, tuple pack segments, and variadic impls pass 15 conformance programs; multi-pack, class/interface packs, `...and`/`...or`/`...expand`, and C++ variadic interop remain open (`W-013`). |
| Generics: Integrated templates | PARTIAL | Same-file template lowering (`SpliceInst`), deferred actions, constraint lookup, and deduction through a class's arguments (`W-396`, F-033) work; cross-library templates (`W-250`) and dependent `match` (`W-397`) remain open. |
| Generics: Template-style structural conformance to nominal constraints | PARTIAL | `template constraint` method and associated-function requirements (`F-010`) pass 2 conformance programs including C++ classes; field requirements (`W-134`), `require` validity blocks (`W-028`), and concept mapping (`W-029`) remain open. |
| Generics: C++ interop — importing C++ templates, instantiating on Carbon types | PARTIAL | C++ class/function/alias/variable templates instantiate on C++ types, builtins, and concrete or symbolic Carbon classes within one library (`F-021`); cross-library use (`W-250`), struct/tuple args (`W-300`), and template-template args (`W-301`) remain open. |
| Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates | PARTIAL | Checked generic functions export as Clang `FunctionTemplateDecl`s and generic classes as `ClassTemplateDecl`s, with integer and `bool` parameters as non-type template parameters (F-036, F-041); other value parameters such as `char`, enclosing-scope generics, and Carbon templates remain `fail_todo`. |
| Generics: C++ interop — C++20 concepts <-> named predicates mapping | PARTIAL | C++20 concepts import as compile-time predicates, run under `-std=c++20` by `interop/cpp_concept_import_predicate.carbon` (PR 176); Carbon interfaces and their aliases export as C++20 concepts (PR 178, F-042, `interop/cpp_concept_export_satisfied.carbon`), and named constraints too (PR 180, F-043); template constraints and calling interface members from C++ (`interop/cpp_concept_export_predicate.carbon`) remain. |
| Functions: separate declaration and definition | DONE | Redeclaration matching checked and tested across parse/check goldens and conformance tests. |
| Functions: function overloading (Carbon-native) | DONE | Closed `overload fn` sets (`F-009`) with generics, cross-library import, positional defaults, and bidirectional C++ export pass 9/9 conformance programs; interface/virtual/self-shape cases remain gated. |
| Functions: C++ interop — importing/calling C++ functions and methods | PARTIAL | Free functions, methods, constructors, and `extern "C"` import with ABI thunks, verified end to end. Known failures: `interop/cpp_builtin_function_call`, `interop/cpp_const_element_operators`, `interop/cpp_rvalue_reference_result`, `interop/cpp_string_literal_argument`. |
| Functions: C++ interop — exporting Carbon functions/methods to C++ | PARTIAL | Reverse interop exports Carbon functions, methods, and statics to C++ with `linkonce_odr`/`weak_odr` thunks. Known failures: `interop/cpp_export_override_method`, `interop/cpp_local_function_callback`. |
| Functions: C++ interop — importing C++ overload sets | DONE | Clang Sema overload resolution including default arguments and literal conversions tested in `check/cpp/`. |
| Functions: C++ interop — open overload sets as extension points (swap etc.) | PARTIAL | ADL `begin`/`end` maps to `Core.Iterate`, and ADL `swap` returning `void` maps to `Core.Swap` (F-026). Other open overload sets, a non-`void` `swap`, and the move-exchange fallback remain unimplemented. |
| Control flow: conditions | PARTIAL | `if`/`else` statements and expressions checked and lowered with golden and conformance coverage. Known failures: `control_flow/if_expression_call_arms`, `control_flow/if_expression_str_and_tuple`. |
| Control flow: loops incl. range-based and C/C++ loop equivalents | PARTIAL | `while`, `for`-in over arrays/ranges/C++ ranges (`Core.Iterate.Next` taking `ref cursor`), `break`, and `continue` work end to end; `for` desugaring through `Core.Match` waits on `W-320`. Known failures: `control_flow/while_true_returns`. |
| Control flow: matching — good switch equivalents | DONE | `match` supports ints, bools, choices, tuples, bindings, guards, exhaustiveness, and dead-arm checks (11/11 conformance programs PASS); fork struct-pattern layer will adopt upstream `c6b54b57e` at sync. |
| Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | PARTIAL | Choice payloads and `std::optional`/`std::variant` interop (`F-020`, `StdOptional`/`StdVariant1..8`) pass 10 conformance programs; non-trivial alternatives (`W-275`), >8 alternatives (`W-276`), and `Core.Optional` `Match` (`W-320`) remain open. |
| Control flow: matching — if-let / let-else combined match+declaration | PARTIAL | `if (let ...)`, `while (let ...)`, and `let ... else` (`F-011`, `refutable_binding.cpp`) pass conformance tests; plain `let`/`var` refutability error (`W-080`), let-chains (`W-081`), and `noreturn` divergence (`W-082`) remain open. |
| C++ interop: threading, atomics, memory model, synchronization | DONE | `std::thread`, `std::atomic`, `std::mutex`, RAII locks, and `condition_variable` pass 7/7 conformance programs (`F-008`), documented in `docs/design/interoperability/threads_and_atomics.md`. |
| Error handling: dedicated control flow constructs | PARTIAL | Postfix `?` (`F-006`) desugars through `Core.Try`, `Core.Result(T, E)` (`Success`/`Failure`), and `Core.ControlFlow(C, B)`, verified with differential C++ oracles. Known failures: `error_handling/result_enum_error`, `error_handling/result_leading_period`. |
| Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions) | PARTIAL | `--cpp-exceptions={auto,none,catch}`, catching thunks returning `Core.Result(T, Cpp.Exception)`, and `carbon/expected.h` landed; remaining exception-interop residues (`W-083`..`W-085`, `W-123`) stay open. |
| Stdlib: fundamental types (bool, iN, fN) | PARTIAL | `bool`, `Int(N)`, `UInt(N)`, `Char`, and `Float(N)` implemented in `core/prelude/` with checked arithmetic and differential tests. Known failures: `stdlib/char_digit_from_literal`, `stdlib/char_plus_integer_literal`, `stdlib/shift_count_other_type`. |
| Stdlib: tuple/array library parts | PARTIAL | Array `Iterate` and variadic tuple `Copy`/`Eq`/`Ordered` impls pass conformance tests; broader array/tuple stdlib helpers remain open (`Core.Array` arrives at upstream sync `947c1eb52`). Known failures: `stdlib/struct_copy`, `stdlib/struct_equality`, `stdlib/tuple_eq_literal`, `types/tuple_from_global_elements`. |
| Stdlib: pointer types | DONE | Pointer `Copy`, `UnformedInit`, `const` conversions, `UnsafeAs`, `Optional(T*)` null-niche, and same-type address `==`/`!=` (`F-025`) work; comparing `T*` with `const T*` remains open. |
| Stdlib: interfaces powering language syntax (operators, conversions) | DONE | Core operator, indexing (`IndirectIndexWith`), conversion, copy, destroy, and iteration interfaces power syntax end to end. |
| Stdlib: String and string-literal types | DONE | Byte-wise `str` comparisons, `i64` indexing, `+`/`+=`, and owning `Core.StringBuf` (`F-014`) pass 6/6 conformance programs; `String.Reserve`/`Append` remain open. |
| Stdlib: Optional | PARTIAL | `Core.Optional(T)` comparisons, checked `Get`, ownership/destruction, and `T*` niche (`F-015`, `F-016`) pass conformance tests, `Core.Optional(T*)` comparison included; `Core.Match` (`W-320`) remains open. Known failures: `stdlib/optional_from_literal`. |
| Stdlib: Slices | DONE | `Core.Slice(T)` and `Core.Buf(T)` with fail-stop bounds checks and `IndirectIndexWith.Ref` (`F-012`) pass conformance tests; destruction hooks will rebase onto upstream `05a7ecbd3`. |
| Stdlib C++ interop: transparent fundamental-type mapping | DONE | `bool`/`char`/`iN`/`uN`/`fN` plus `CppCompat` integer adapters map transparently in `check/cpp/type_mapping.cpp`. |
| Stdlib C++ interop: transparent non-owning string mapping | PARTIAL | Bidirectional `str` <-> `std::string_view` mapping tested in `check/cpp/custom_type_mapping.cpp` and conformance programs. Known failures: `interop/cpp_const_string_to_str`. |
| Stdlib C++ interop: transparent non-owning contiguous container mapping (incl. owning->view) | DONE | Bidirectional `std::span` <-> `Core.Slice` mapping including owning-container views (`F-012`) passes conformance tests. |
| Stdlib C++ interop: transparent iteration-abstraction mapping | PARTIAL | Range-`for` over C++ ranges through synthesized `Core.Iterate` (member and ADL `begin`/`end`) tested end to end. Known failures: `interop/cpp_range_unordered_containers`, `interop/cpp_range_vector_cpp20`. |
| Project: toolchain drop-in usage as Clang C++ toolchain with common Make/CMake build systems | DONE | `clang`/`clang++`/`clang-cl`/`lld` busybox symlinks with on-demand runtimes pass drop-in Make and CMake integration tests. |
| Project: toolchain implements most 0.1 language features incl. C++ interop without undermining evaluation | PARTIAL | Core language, generics, sum types, `?`, unions, overloading, and C++ interop compile and run on Linux; remaining C++ interop, cross-library template, and variadic gaps keep this PARTIAL. |
| Project: installs on Windows, macOS, and Linux and builds working programs | PARTIAL | Linux x86-64 builds and runs; macOS (`W-153`) and Windows packaging/runtimes lack live fork CI verification (single Linux proxy test needs replacement). |
| Project: CMake build-system integration plus Make documentation | DONE | First-class CMake language modules (`cmake/`), `examples/cmake/`, and `docs/guides/build_systems.md` landed; Bazel install target (`W-128`) awaits Cloud Build CI. |
| Project: detailed safety strategy | DONE | `docs/design/safety/README.md` covers Strict/Permissive modes, per-category enforcement, build modes, and Rust ecosystem reuse (proposal `p005914`). |
| Project: detailed and concrete design for safe Carbon (type/init/spatial/temporal/mutation + safe-Rust-interop analysis) | MISSING | Held PR 53 (`SAFE-1/2/3`) abandoned after upstream removed `bound` (`bd116f5e8`); fresh concise design doc planned after upstream sync. |
| Project: basic evaluator documentation (getting started to FAQs) | DONE | `docs/guides/{getting_started,tutorial,evaluator_faq}.md` and 10 sample-checked tutorial programs pass `check_samples.py` and `runner.py --self-test`; downloadable fork artifact (`W-152`) pending CI. |
| Goal: design docs documented, cohesive, understandable without placeholders | PARTIAL | `fork/designdocs/check_samples.py` checks 70 fixtures across `docs/design/`; `docs/design/README.md` retains one placeholder for safe Carbon (`Lifetime and move semantics`) until the post-sync safety design lands. |
