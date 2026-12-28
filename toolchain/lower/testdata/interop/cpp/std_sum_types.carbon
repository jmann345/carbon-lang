// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/std_sum_types.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/std_sum_types.carbon

// Fork (SV-1, fork/sumtype-interop/plan.md §1, F-020): the conversions as
// LLVM IR: the C++ object keeps libc++'s layout in its own alloca and is read
// only through the accessor thunks; the Carbon sum type is a separate alloca
// of the `choice` layout (`<{ <{ i1, [3 x i8] }>, [4 x i8] }>` for
// `StdOptional(i32)`), written by `Some`'s constructor or the `None`
// constant's copy; the reverse builds the C++ object by its default
// constructor and `emplace`.

// --- sum.h

// Mocks of libc++'s `std::optional` and `std::variant`, as string_view.carbon
// and span.carbon mock theirs, so the goldens are hermetic: the members the
// conversions call (`has_value`, `value`, `emplace`, `index`, `std::get`),
// libc++'s inline namespace, and `size_t` pinned by `--target`.
namespace std {
  using size_t = __SIZE_TYPE__;

  inline namespace __1 {
    template <typename T>
    class optional {
     public:
      optional() : value_(), engaged_(false) {}
      optional(T value) : value_(value), engaged_(true) {}
      bool has_value() const { return engaged_; }
      const T& value() const { return value_; }
      template <typename... A>
      T& emplace(A&&... args) {
        value_ = T(args...);
        engaged_ = true;
        return value_;
      }

     private:
      T value_;
      bool engaged_;
    };

    struct monostate {};

    template <typename... Ts>
    class variant {
     public:
      variant() : index_(0) { emplace<0>(); }
      size_t index() const { return index_; }
      template <size_t I, typename... A>
      __type_pack_element<I, Ts...>& emplace(A&&... args) {
        index_ = I;
        auto* p = reinterpret_cast<__type_pack_element<I, Ts...>*>(storage_);
        *p = __type_pack_element<I, Ts...>(args...);
        return *p;
      }
      alignas(8) unsigned char storage_[8];
      size_t index_;
    };

    template <size_t I, typename... Ts>
    const __type_pack_element<I, Ts...>& get(const variant<Ts...>& v) {
      return *reinterpret_cast<const __type_pack_element<I, Ts...>*>(
          v.storage_);
    }
  }
}

inline auto MakeOptional(int n) -> std::optional<int> {
  if (n > 0) return std::optional<int>(n);
  return std::optional<int>();
}

inline auto IntOrHalf(int n) -> std::variant<int, double> {
  std::variant<int, double> v;
  if (n > 0) {
    v.emplace<0>(n);
  } else {
    v.emplace<1>(n * 0.5);
  }
  return v;
}

inline auto Take(std::optional<int> o) -> int {
  return o.has_value() ? o.value() : -1;
}

inline auto TakeVariant(std::variant<int, double> v) -> int {
  return static_cast<int>(v.index());
}

// --- optional.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

fn F(n: i32) -> i32 {
  match (Cpp.MakeOptional(n)) {
    case .Some(v: i32) => {
      return v;
    }
    case .None => {
      return -1;
    }
  }
  return -2;
}

fn G(n: i32) -> i32 {
  return Cpp.Take(Core.CppCompat.StdOptional(i32).Some(n));
}

// --- variant.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

fn H(n: i32) -> i32 {
  match (Cpp.IntOrHalf(n)) {
    case .Alt0(i: i32) => {
      return i;
    }
    case .Alt1(unused d: f64) => {
      return -1;
    }
  }
  return -2;
}

fn K(d: f64) -> i32 {
  return Cpp.TakeVariant(Core.CppCompat.StdVariant2(i32, f64).Alt1(d));
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'optional.carbon'
// CHECK:STDOUT: source_filename = "optional.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.std::__1::optional" = type <{ i32, i8, [3 x i8] }>
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z12MakeOptionali = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNSt3__18optionalIiEC2Ei = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNSt3__18optionalIiEC2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNKSt3__18optionalIiE9has_valueEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNKSt3__18optionalIiE5valueEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z4TakeNSt3__18optionalIiEE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNSt3__18optionalIiE7emplaceIJiEEERiDpOT_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @StdOptional.val.7e8 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @StdOptional.val.7e8.Copy.WithSelf.Op.call = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @StdOptional.val.5c3.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @.str = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `MakeOptional`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [96 x i8] c"carbon: C++ exception escaped into Carbon through `std::optional<int>::has_value`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.2 = private unnamed_addr constant [92 x i8] c"carbon: C++ exception escaped into Carbon through `std::optional<int>::value`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.3 = private unnamed_addr constant [71 x i8] c"carbon: C++ exception escaped into Carbon through `Take`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.4 = private unnamed_addr constant [95 x i8] c"carbon: C++ exception escaped into Carbon through `std::optional<int>::optional`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.5 = private unnamed_addr constant [94 x i8] c"carbon: C++ exception escaped into Carbon through `std::optional<int>::emplace`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Main(i32 %n) #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_28.1.temp = alloca [8 x i8], align 4, !dbg !29
// CHECK:STDOUT:   %.loc7_29.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !30
// CHECK:STDOUT:   %.loc7_29.2.temp = alloca i1, align 1, !dbg !30
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc7_28.1.temp), !dbg !29
// CHECK:STDOUT:   call void @_Z12MakeOptionali.carbon_thunk._(i32 %n, ptr %.loc7_28.1.temp), !dbg !29
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc7_29.1.temp), !dbg !30
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc7_29.2.temp), !dbg !30
// CHECK:STDOUT:   call void @_ZNKSt3__18optionalIiE9has_valueEv.carbon_thunk._(ptr %.loc7_28.1.temp, ptr %.loc7_29.2.temp), !dbg !30
// CHECK:STDOUT:   %.loc7_29.5 = load i8, ptr %.loc7_29.2.temp, align 1, !dbg !30
// CHECK:STDOUT:   %.loc7_29.51 = trunc i8 %.loc7_29.5 to i1, !dbg !30
// CHECK:STDOUT:   br i1 %.loc7_29.51, label %.loc7_29.1, label %.loc7_29.2, !dbg !30
// CHECK:STDOUT:
// CHECK:STDOUT: .loc7_29.1:                                       ; preds = %entry
// CHECK:STDOUT:   %value__carbon_thunk.call = call ptr @_ZNKSt3__18optionalIiE5valueEv.carbon_thunk._(ptr %.loc7_28.1.temp), !dbg !30
// CHECK:STDOUT:   %.loc7_29.10 = load i32, ptr %value__carbon_thunk.call, align 4, !dbg !30
// CHECK:STDOUT:   call void @_CSome.StdOptional.CppCompat.Core.55456748a8a2eb70(ptr %.loc7_29.1.temp, i32 %.loc7_29.10), !dbg !30
// CHECK:STDOUT:   br label %.loc7_29.3, !dbg !30
// CHECK:STDOUT:
// CHECK:STDOUT: .loc7_29.2:                                       ; preds = %entry
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc7_29.1.temp, ptr align 4 @StdOptional.val.7e8.Copy.WithSelf.Op.call, i64 8, i1 false), !dbg !30
// CHECK:STDOUT:   br label %.loc7_29.3, !dbg !30
// CHECK:STDOUT:
// CHECK:STDOUT: .loc7_29.3:                                       ; preds = %.loc7_29.2, %.loc7_29.1
// CHECK:STDOUT:   %.loc8_24.3.discriminant = getelementptr inbounds nuw i8, ptr %.loc7_29.1.temp, i64 0, !dbg !33
// CHECK:STDOUT:   %.loc8_24.4 = load i8, ptr %.loc8_24.3.discriminant, align 1, !dbg !33
// CHECK:STDOUT:   %.loc8_24.42 = trunc i8 %.loc8_24.4 to i1, !dbg !33
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc8 = icmp eq i1 false, %.loc8_24.42, !dbg !33
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc8, label %match.case.then.loc8, label %match.case.else.loc8, !dbg !33
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc8:                             ; preds = %.loc7_29.3
// CHECK:STDOUT:   %.loc8_24.7.payload = getelementptr inbounds nuw i8, ptr %.loc7_29.1.temp, i64 4, !dbg !33
// CHECK:STDOUT:   %.loc8_24.8.Some = getelementptr inbounds nuw i8, ptr %.loc8_24.7.payload, i64 0, !dbg !33
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc8_24.8.Some, i64 0, !dbg !33
// CHECK:STDOUT:   %.loc8_24.9 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !33
// CHECK:STDOUT:   ret i32 %.loc8_24.9, !dbg !36
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc8:                             ; preds = %.loc7_29.3
// CHECK:STDOUT:   %.loc11_16.3.discriminant = getelementptr inbounds nuw i8, ptr %.loc7_29.1.temp, i64 0, !dbg !37
// CHECK:STDOUT:   %.loc11_16.4 = load i8, ptr %.loc11_16.3.discriminant, align 1, !dbg !37
// CHECK:STDOUT:   %.loc11_16.43 = trunc i8 %.loc11_16.4 to i1, !dbg !37
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc11 = icmp eq i1 true, %.loc11_16.43, !dbg !37
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc11, label %match.case.then.loc11, label %match.case.else.loc11, !dbg !37
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc11:                            ; preds = %match.case.else.loc11, %match.case.else.loc8
// CHECK:STDOUT:   ret i32 -1, !dbg !38
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc11:                            ; preds = %match.case.else.loc8
// CHECK:STDOUT:   br label %match.case.then.loc11, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z12MakeOptionali.carbon_thunk._(i32 noundef %n, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %n.addr = alloca i32, align 4
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %n, ptr %n.addr, align 4, !tbaa !62
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %1 = load i32, ptr %n.addr, align 4, !tbaa !62
// CHECK:STDOUT:   %call = invoke i64 @_Z12MakeOptionali(i32 noundef %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %coerce.val.ii = trunc i64 %call to i40
// CHECK:STDOUT:   store i40 %coerce.val.ii, ptr %0, align 4
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %2 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %2, 0
// CHECK:STDOUT:   store ptr %3, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %2, 1
// CHECK:STDOUT:   store i32 %4, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 78) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #8
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #9
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNKSt3__18optionalIiE9has_valueEv.carbon_thunk._(ptr noundef nonnull align 4 dereferenceable(5) %this, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !71
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !71
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !65, !nonnull !72, !align !73
// CHECK:STDOUT:   %call = invoke noundef zeroext i1 @_ZNKSt3__18optionalIiE9has_valueEv(ptr noundef nonnull align 4 dereferenceable(5) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %storedv = zext i1 %call to i8
// CHECK:STDOUT:   store i8 %storedv, ptr %0, align 1, !tbaa !74
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %2 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %2, 0
// CHECK:STDOUT:   store ptr %3, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %2, 1
// CHECK:STDOUT:   store i32 %4, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 95) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #8
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #9
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 4 dereferenceable(4) ptr @_ZNKSt3__18optionalIiE5valueEv.carbon_thunk._(ptr noundef nonnull align 4 dereferenceable(5) %this) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !65, !nonnull !72, !align !73
// CHECK:STDOUT:   %call = invoke noundef nonnull align 4 dereferenceable(4) ptr @_ZNKSt3__18optionalIiE5valueEv(ptr noundef nonnull align 4 dereferenceable(5) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret ptr %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.2, i64 noundef 91) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #8
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #9
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CG.Main(i32 %n) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_57.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !47
// CHECK:STDOUT:   %.loc19_57.4.temp = alloca [8 x i8], align 4, !dbg !47
// CHECK:STDOUT:   %args.var = alloca i32, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_57.1.temp), !dbg !47
// CHECK:STDOUT:   call void @_CSome.StdOptional.CppCompat.Core.55456748a8a2eb70(ptr %.loc19_57.1.temp, i32 %n), !dbg !47
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_57.4.temp), !dbg !47
// CHECK:STDOUT:   call void @_ZNSt3__18optionalIiEC1Ev.carbon_thunk.(ptr %.loc19_57.4.temp), !dbg !47
// CHECK:STDOUT:   %.loc19_57.9.discriminant = getelementptr inbounds nuw i8, ptr %.loc19_57.1.temp, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc19_57.10 = load i8, ptr %.loc19_57.9.discriminant, align 1, !dbg !47
// CHECK:STDOUT:   %.loc19_57.101 = trunc i8 %.loc19_57.10 to i1, !dbg !47
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 false, %.loc19_57.101, !dbg !47
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc19_57.1, label %.loc19_57.2, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: .loc19_57.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc19_57.13.payload = getelementptr inbounds nuw i8, ptr %.loc19_57.1.temp, i64 4, !dbg !47
// CHECK:STDOUT:   %.loc19_57.14.Some = getelementptr inbounds nuw i8, ptr %.loc19_57.13.payload, i64 0, !dbg !47
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc19_57.14.Some, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc19_57.15 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !47
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %args.var)
// CHECK:STDOUT:   store i32 %.loc19_57.15, ptr %args.var, align 4
// CHECK:STDOUT:   %emplace__carbon_thunk.call = call ptr @_ZNSt3__18optionalIiE7emplaceIJiEEERiDpOT_.carbon_thunk._v(ptr %.loc19_57.4.temp, ptr %args.var), !dbg !47
// CHECK:STDOUT:   br label %.loc19_57.3, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: .loc19_57.2:                                      ; preds = %entry
// CHECK:STDOUT:   br label %.loc19_57.3, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: .loc19_57.3:                                      ; preds = %.loc19_57.2, %.loc19_57.1
// CHECK:STDOUT:   %Take__carbon_thunk.call = call i32 @_Z4TakeNSt3__18optionalIiEE.carbon_thunk._(ptr %.loc19_57.4.temp), !dbg !48
// CHECK:STDOUT:   ret i32 %Take__carbon_thunk.call, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z4TakeNSt3__18optionalIiEE.carbon_thunk._(ptr noundef %o) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.std::__1::optional", align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %o, ptr %o.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %0 = load ptr, ptr %o.addr, align 8, !tbaa !65
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %agg.tmp, ptr align 4 %0, i64 8, i1 false), !tbaa.struct !76
// CHECK:STDOUT:   %1 = load i64, ptr %agg.tmp, align 4
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z4TakeNSt3__18optionalIiEE(i64 %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %2 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %2, 0
// CHECK:STDOUT:   store ptr %3, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %2, 1
// CHECK:STDOUT:   store i32 %4, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.3, i64 noundef 70) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #8
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #9
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNSt3__18optionalIiEC1Ev.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !65
// CHECK:STDOUT:   invoke void @_ZNSt3__18optionalIiEC2Ev(ptr noundef nonnull align 4 dereferenceable(5) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.4, i64 noundef 94) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #8
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #9
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__18optionalIiE7emplaceIJiEEERiDpOT_.carbon_thunk._v(ptr noundef nonnull align 4 dereferenceable(5) %this, ptr noundef %args) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %args.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   store ptr %args, ptr %args.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !65, !nonnull !72, !align !73
// CHECK:STDOUT:   %1 = load ptr, ptr %args.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %call = invoke noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__18optionalIiE7emplaceIJiEEERiDpOT_(ptr noundef nonnull align 4 dereferenceable(5) %0, ptr noundef nonnull align 4 dereferenceable(4) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret ptr %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %2 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %2, 0
// CHECK:STDOUT:   store ptr %3, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %2, 1
// CHECK:STDOUT:   store i32 %4, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.5, i64 noundef 93) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #8
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #9
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.StdOptional.CppCompat.Core.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !54 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !56
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !56
// CHECK:STDOUT:   %Some = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !56
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !57
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @StdOptional.val.5c3.anon, i64 8, i1 false), !dbg !56
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Some, align 4, !dbg !56
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Some, i64 0, !dbg !57
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !57
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local i64 @_Z12MakeOptionali(i32 noundef %n) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.std::__1::optional", align 4
// CHECK:STDOUT:   %n.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %n, ptr %n.addr, align 4, !tbaa !62
// CHECK:STDOUT:   %0 = load i32, ptr %n.addr, align 4, !tbaa !62
// CHECK:STDOUT:   %cmp = icmp sgt i32 %0, 0
// CHECK:STDOUT:   br i1 %cmp, label %if.then, label %if.end
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %1 = load i32, ptr %n.addr, align 4, !tbaa !62
// CHECK:STDOUT:   call void @_ZNSt3__18optionalIiEC2Ei(ptr noundef nonnull align 4 dereferenceable(5) %retval, i32 noundef %1)
// CHECK:STDOUT:   br label %return
// CHECK:STDOUT:
// CHECK:STDOUT: if.end:                                           ; preds = %entry
// CHECK:STDOUT:   call void @_ZNSt3__18optionalIiEC2Ev(ptr noundef nonnull align 4 dereferenceable(5) %retval)
// CHECK:STDOUT:   br label %return
// CHECK:STDOUT:
// CHECK:STDOUT: return:                                           ; preds = %if.end, %if.then
// CHECK:STDOUT:   %2 = load i64, ptr %retval, align 4
// CHECK:STDOUT:   ret i64 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #5 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #9
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZNSt3__18optionalIiEC2Ei(ptr noundef nonnull align 4 dereferenceable(5) %this, i32 noundef %value) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %value.addr = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   store i32 %value, ptr %value.addr, align 4, !tbaa !62
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %value_ = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %value.addr, align 4, !tbaa !62
// CHECK:STDOUT:   store i32 %0, ptr %value_, align 4, !tbaa !68
// CHECK:STDOUT:   %engaged_ = getelementptr inbounds nuw i8, ptr %this1, i64 4
// CHECK:STDOUT:   store i8 1, ptr %engaged_, align 4, !tbaa !69
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZNSt3__18optionalIiEC2Ev(ptr noundef nonnull align 4 dereferenceable(5) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %value_ = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   store i32 0, ptr %value_, align 4, !tbaa !68
// CHECK:STDOUT:   %engaged_ = getelementptr inbounds nuw i8, ptr %this1, i64 4
// CHECK:STDOUT:   store i8 0, ptr %engaged_, align 4, !tbaa !69
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef zeroext i1 @_ZNKSt3__18optionalIiE9has_valueEv(ptr noundef nonnull align 4 dereferenceable(5) %this) #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %engaged_ = getelementptr inbounds nuw i8, ptr %this1, i64 4
// CHECK:STDOUT:   %0 = load i8, ptr %engaged_, align 4, !tbaa !69, !range !75, !noundef !72
// CHECK:STDOUT:   %loadedv = trunc i8 %0 to i1
// CHECK:STDOUT:   ret i1 %loadedv
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef nonnull align 4 dereferenceable(4) ptr @_ZNKSt3__18optionalIiE5valueEv(ptr noundef nonnull align 4 dereferenceable(5) %this) #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %value_ = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   ret ptr %value_
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z4TakeNSt3__18optionalIiEE(i64 %o.coerce) #7 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o = alloca %"class.std::__1::optional", align 4
// CHECK:STDOUT:   store i64 %o.coerce, ptr %o, align 4
// CHECK:STDOUT:   %call = call noundef zeroext i1 @_ZNKSt3__18optionalIiE9has_valueEv(ptr noundef nonnull align 4 dereferenceable(5) %o)
// CHECK:STDOUT:   br i1 %call, label %cond.true, label %cond.false
// CHECK:STDOUT:
// CHECK:STDOUT: cond.true:                                        ; preds = %entry
// CHECK:STDOUT:   %call1 = call noundef nonnull align 4 dereferenceable(4) ptr @_ZNKSt3__18optionalIiE5valueEv(ptr noundef nonnull align 4 dereferenceable(5) %o)
// CHECK:STDOUT:   %0 = load i32, ptr %call1, align 4, !tbaa !62
// CHECK:STDOUT:   br label %cond.end
// CHECK:STDOUT:
// CHECK:STDOUT: cond.false:                                       ; preds = %entry
// CHECK:STDOUT:   br label %cond.end
// CHECK:STDOUT:
// CHECK:STDOUT: cond.end:                                         ; preds = %cond.false, %cond.true
// CHECK:STDOUT:   %cond = phi i32 [ %0, %cond.true ], [ -1, %cond.false ]
// CHECK:STDOUT:   ret i32 %cond
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__18optionalIiE7emplaceIJiEEERiDpOT_(ptr noundef nonnull align 4 dereferenceable(5) %this, ptr noundef nonnull align 4 dereferenceable(4) %args) #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %args.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   store ptr %args, ptr %args.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %0 = load ptr, ptr %args.addr, align 8, !tbaa !78, !nonnull !72, !align !73
// CHECK:STDOUT:   %1 = load i32, ptr %0, align 4, !tbaa !62
// CHECK:STDOUT:   %value_ = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   store i32 %1, ptr %value_, align 4, !tbaa !68
// CHECK:STDOUT:   %engaged_ = getelementptr inbounds nuw i8, ptr %this1, i64 4
// CHECK:STDOUT:   store i8 1, ptr %engaged_, align 4, !tbaa !69
// CHECK:STDOUT:   %value_2 = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   ret ptr %value_2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSome.StdOptional.CppCompat.Core.55456748a8a2eb70, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 2, 0, 1 }
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 5, 6, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZNSt3__18optionalIiEC2Ev, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { inlinehint mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #8 = { noreturn }
// CHECK:STDOUT: attributes #9 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!79, !80, !81, !82, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!84}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "optional.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 6, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !24 = !DILocalVariable(arg: 1, scope: !23, type: !6)
// CHECK:STDOUT: !29 = !DILocation(line: 7, column: 10, scope: !23)
// CHECK:STDOUT: !30 = !DILocation(line: 7, column: 9, scope: !23)
// CHECK:STDOUT: !31 = !{!10, !6}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !DILocation(line: 8, column: 5, scope: !23)
// CHECK:STDOUT: !36 = !DILocation(line: 9, column: 7, scope: !23)
// CHECK:STDOUT: !37 = !DILocation(line: 11, column: 5, scope: !23)
// CHECK:STDOUT: !38 = !DILocation(line: 12, column: 7, scope: !23)
// CHECK:STDOUT: !39 = !DILocation(line: 7, column: 3, scope: !23)
// CHECK:STDOUT: !40 = !{!24}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !4, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !50)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !6)
// CHECK:STDOUT: !47 = !DILocation(line: 19, column: 19, scope: !41)
// CHECK:STDOUT: !48 = !DILocation(line: 19, column: 10, scope: !41)
// CHECK:STDOUT: !49 = !DILocation(line: 19, column: 3, scope: !41)
// CHECK:STDOUT: !50 = !{!42}
// CHECK:STDOUT: !53 = !DIFile(filename: "{{.*}}/prelude/types/cpp/sum.carbon", directory: "")
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.StdOptional.CppCompat.Core.55456748a8a2eb70", scope: null, file: !53, line: 30, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !58)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !6)
// CHECK:STDOUT: !56 = !DILocation(line: 30, column: 1, scope: !54)
// CHECK:STDOUT: !57 = !DILocation(line: 31, column: 17, scope: !54)
// CHECK:STDOUT: !58 = !{!55}
// CHECK:STDOUT: !59 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !60 = !{!"omnipotent char", !59, i64 0}
// CHECK:STDOUT: !61 = !{!"int", !60, i64 0}
// CHECK:STDOUT: !62 = !{!61, !61, i64 0}
// CHECK:STDOUT: !63 = !{!"any pointer", !60, i64 0}
// CHECK:STDOUT: !64 = !{!"p1 _ZTSNSt3__18optionalIiEE", !63, i64 0}
// CHECK:STDOUT: !65 = !{!64, !64, i64 0}
// CHECK:STDOUT: !66 = !{!"bool", !60, i64 0}
// CHECK:STDOUT: !67 = !{!"_ZTSNSt3__18optionalIiEE", !61, i64 0, !66, i64 4}
// CHECK:STDOUT: !68 = !{!67, !61, i64 0}
// CHECK:STDOUT: !69 = !{!67, !66, i64 4}
// CHECK:STDOUT: !70 = !{!"p1 bool", !63, i64 0}
// CHECK:STDOUT: !71 = !{!70, !70, i64 0}
// CHECK:STDOUT: !72 = !{}
// CHECK:STDOUT: !73 = !{i64 4}
// CHECK:STDOUT: !74 = !{!66, !66, i64 0}
// CHECK:STDOUT: !75 = !{i8 0, i8 2}
// CHECK:STDOUT: !76 = !{i64 0, i64 4, !62, i64 4, i64 1, !74}
// CHECK:STDOUT: !77 = !{!"p1 int", !63, i64 0}
// CHECK:STDOUT: !78 = !{!77, !77, i64 0}
// CHECK:STDOUT: !79 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !80 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !81 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !82 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !83 = !{!"__libc_errno", !61, i64 0}
// CHECK:STDOUT: !84 = !{!83, !61, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'variant.carbon'
// CHECK:STDOUT: source_filename = "variant.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.std::__1::variant" = type { [8 x i8], i64 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z9IntOrHalfi = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNSt3__17variantIJidEEC2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNSt3__17variantIJidEE7emplaceILm0EJRiEEER19__type_pack_elementIXT_EJidEEDpOT0_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNSt3__17variantIJidEE7emplaceILm1EJdEEER19__type_pack_elementIXT_EJidEEDpOT0_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNSt3__17variantIJidEE7emplaceILm0EJEEER19__type_pack_elementIXT_EJidEEDpOT0_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNKSt3__17variantIJidEE5indexEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNSt3__13getILm0EJidEEERK19__type_pack_elementIXT_EJDpT0_EERKNS_7variantIJS3_EEE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNSt3__13getILm1EJidEEERK19__type_pack_elementIXT_EJDpT0_EERKNS_7variantIJS3_EEE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z11TakeVariantNSt3__17variantIJidEEE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNSt3__17variantIJidEE7emplaceILm0EJiEEER19__type_pack_elementIXT_EJidEEDpOT0_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @StdVariant2.val.317.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @StdVariant2.val.898.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @.str = private unnamed_addr constant [76 x i8] c"carbon: C++ exception escaped into Carbon through `IntOrHalf`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [99 x i8] c"carbon: C++ exception escaped into Carbon through `std::variant<int, double>::index`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.2 = private unnamed_addr constant [75 x i8] c"carbon: C++ exception escaped into Carbon through `std::get`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.3 = private unnamed_addr constant [78 x i8] c"carbon: C++ exception escaped into Carbon through `TakeVariant`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.4 = private unnamed_addr constant [101 x i8] c"carbon: C++ exception escaped into Carbon through `std::variant<int, double>::variant`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.5 = private unnamed_addr constant [101 x i8] c"carbon: C++ exception escaped into Carbon through `std::variant<int, double>::emplace`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CH.Main(i32 %n) #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_25.1.temp = alloca [16 x i8], align 8, !dbg !97
// CHECK:STDOUT:   %.loc7_26.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !98
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc7_25.1.temp), !dbg !97
// CHECK:STDOUT:   call void @_Z9IntOrHalfi.carbon_thunk._(i32 %n, ptr %.loc7_25.1.temp), !dbg !97
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc7_26.1.temp), !dbg !98
// CHECK:STDOUT:   %index__carbon_thunk.call = call i64 @_ZNKSt3__17variantIJidEE5indexEv.carbon_thunk._(ptr %.loc7_25.1.temp), !dbg !98
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc7 = icmp eq i64 %index__carbon_thunk.call, 0, !dbg !98
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc7, label %.loc7_26.1, label %.loc7_26.2, !dbg !98
// CHECK:STDOUT:
// CHECK:STDOUT: .loc7_26.1:                                       ; preds = %entry
// CHECK:STDOUT:   %get__carbon_thunk.call.loc7_26.1 = call ptr @_ZNSt3__13getILm0EJidEEERK19__type_pack_elementIXT_EJDpT0_EERKNS_7variantIJS3_EEE.carbon_thunk._(ptr %.loc7_25.1.temp), !dbg !98
// CHECK:STDOUT:   %.loc7_26.16 = load i32, ptr %get__carbon_thunk.call.loc7_26.1, align 4, !dbg !98
// CHECK:STDOUT:   call void @_CAlt0.StdVariant2.CppCompat.Core.d7f06cd99371508c(ptr %.loc7_26.1.temp, i32 %.loc7_26.16), !dbg !98
// CHECK:STDOUT:   br label %.loc7_26.3, !dbg !98
// CHECK:STDOUT:
// CHECK:STDOUT: .loc7_26.2:                                       ; preds = %entry
// CHECK:STDOUT:   %get__carbon_thunk.call.loc7_26.2 = call ptr @_ZNSt3__13getILm1EJidEEERK19__type_pack_elementIXT_EJDpT0_EERKNS_7variantIJS3_EEE.carbon_thunk._(ptr %.loc7_25.1.temp), !dbg !98
// CHECK:STDOUT:   %.loc7_26.25 = load double, ptr %get__carbon_thunk.call.loc7_26.2, align 8, !dbg !98
// CHECK:STDOUT:   call void @_CAlt1.StdVariant2.CppCompat.Core.d7f06cd99371508c(ptr %.loc7_26.1.temp, double %.loc7_26.25), !dbg !98
// CHECK:STDOUT:   br label %.loc7_26.3, !dbg !98
// CHECK:STDOUT:
// CHECK:STDOUT: .loc7_26.3:                                       ; preds = %.loc7_26.2, %.loc7_26.1
// CHECK:STDOUT:   %.loc8_24.3.discriminant = getelementptr inbounds nuw i8, ptr %.loc7_26.1.temp, i64 0, !dbg !99
// CHECK:STDOUT:   %.loc8_24.4 = load i8, ptr %.loc8_24.3.discriminant, align 1, !dbg !99
// CHECK:STDOUT:   %.loc8_24.41 = trunc i8 %.loc8_24.4 to i1, !dbg !99
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc8 = icmp eq i1 false, %.loc8_24.41, !dbg !99
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc8, label %match.case.then.loc8, label %match.case.else.loc8, !dbg !99
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc8:                             ; preds = %.loc7_26.3
// CHECK:STDOUT:   %.loc8_24.7.payload = getelementptr inbounds nuw i8, ptr %.loc7_26.1.temp, i64 8, !dbg !99
// CHECK:STDOUT:   %.loc8_24.8.Alt0 = getelementptr inbounds nuw i8, ptr %.loc8_24.7.payload, i64 0, !dbg !99
// CHECK:STDOUT:   %tuple.elem0.loc8.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc8_24.8.Alt0, i64 0, !dbg !99
// CHECK:STDOUT:   %.loc8_24.9 = load i32, ptr %tuple.elem0.loc8.tuple.elem, align 4, !dbg !99
// CHECK:STDOUT:   ret i32 %.loc8_24.9, !dbg !102
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc8:                             ; preds = %.loc7_26.3
// CHECK:STDOUT:   %.loc11_31.3.discriminant = getelementptr inbounds nuw i8, ptr %.loc7_26.1.temp, i64 0, !dbg !103
// CHECK:STDOUT:   %.loc11_31.4 = load i8, ptr %.loc11_31.3.discriminant, align 1, !dbg !103
// CHECK:STDOUT:   %.loc11_31.42 = trunc i8 %.loc11_31.4 to i1, !dbg !103
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc11 = icmp eq i1 true, %.loc11_31.42, !dbg !103
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc11, label %match.case.then.loc11, label %match.case.else.loc11, !dbg !103
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc11:                            ; preds = %match.case.else.loc11, %match.case.else.loc8
// CHECK:STDOUT:   %.loc11_31.7.payload = getelementptr inbounds nuw i8, ptr %.loc7_26.1.temp, i64 8, !dbg !103
// CHECK:STDOUT:   %.loc11_31.8.Alt1 = getelementptr inbounds nuw i8, ptr %.loc11_31.7.payload, i64 0, !dbg !103
// CHECK:STDOUT:   %tuple.elem0.loc11.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc11_31.8.Alt1, i64 0, !dbg !103
// CHECK:STDOUT:   %.loc11_31.9 = load double, ptr %tuple.elem0.loc11.tuple.elem, align 8, !dbg !103
// CHECK:STDOUT:   ret i32 -1, !dbg !105
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc11:                            ; preds = %match.case.else.loc8
// CHECK:STDOUT:   br label %match.case.then.loc11, !dbg !106
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z9IntOrHalfi.carbon_thunk._(i32 noundef %n, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %n.addr = alloca i32, align 4
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %n, ptr %n.addr, align 4, !tbaa !62
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %1 = load i32, ptr %n.addr, align 4, !tbaa !62
// CHECK:STDOUT:   %call = invoke { i64, i64 } @_Z9IntOrHalfi(i32 noundef %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %2 = getelementptr inbounds nuw i8, ptr %0, i64 0
// CHECK:STDOUT:   %3 = extractvalue { i64, i64 } %call, 0
// CHECK:STDOUT:   store i64 %3, ptr %2, align 8
// CHECK:STDOUT:   %4 = getelementptr inbounds nuw i8, ptr %0, i64 8
// CHECK:STDOUT:   %5 = extractvalue { i64, i64 } %call, 1
// CHECK:STDOUT:   store i64 %5, ptr %4, align 8
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   store ptr %7, ptr %exn.slot, align 8
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %6, 1
// CHECK:STDOUT:   store i32 %8, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %9 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 75) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #9
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %10 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %11 = extractvalue { ptr, i32 } %10, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %11) #10
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i64 @_ZNKSt3__17variantIJidEE5indexEv.carbon_thunk._(ptr noundef nonnull align 8 dereferenceable(16) %this) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !128, !nonnull !72, !align !136
// CHECK:STDOUT:   %call = invoke noundef i64 @_ZNKSt3__17variantIJidEE5indexEv(ptr noundef nonnull align 8 dereferenceable(16) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i64 %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 98) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #9
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #10
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__13getILm0EJidEEERK19__type_pack_elementIXT_EJDpT0_EERKNS_7variantIJS3_EEE.carbon_thunk._(ptr noundef %v) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %v, ptr %v.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %0 = load ptr, ptr %v.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %call = invoke noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__13getILm0EJidEEERK19__type_pack_elementIXT_EJDpT0_EERKNS_7variantIJS3_EEE(ptr noundef nonnull align 8 dereferenceable(16) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret ptr %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.2, i64 noundef 74) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #9
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #10
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 8 dereferenceable(8) ptr @_ZNSt3__13getILm1EJidEEERK19__type_pack_elementIXT_EJDpT0_EERKNS_7variantIJS3_EEE.carbon_thunk._(ptr noundef %v) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %v, ptr %v.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %0 = load ptr, ptr %v.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %call = invoke noundef nonnull align 8 dereferenceable(8) ptr @_ZNSt3__13getILm1EJidEEERK19__type_pack_elementIXT_EJDpT0_EERKNS_7variantIJS3_EEE(ptr noundef nonnull align 8 dereferenceable(16) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret ptr %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.2, i64 noundef 74) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #9
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #10
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CK.Main(double %d) #0 !dbg !108 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_69.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !114
// CHECK:STDOUT:   %.loc19_69.4.temp = alloca [16 x i8], align 8, !dbg !114
// CHECK:STDOUT:   %args.var.1 = alloca i32, align 4
// CHECK:STDOUT:   %args.var.2 = alloca double, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_69.1.temp), !dbg !114
// CHECK:STDOUT:   call void @_CAlt1.StdVariant2.CppCompat.Core.d7f06cd99371508c(ptr %.loc19_69.1.temp, double %d), !dbg !114
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_69.4.temp), !dbg !114
// CHECK:STDOUT:   call void @_ZNSt3__17variantIJidEEC1Ev.carbon_thunk.(ptr %.loc19_69.4.temp), !dbg !114
// CHECK:STDOUT:   %.loc19_69.9.discriminant = getelementptr inbounds nuw i8, ptr %.loc19_69.1.temp, i64 0, !dbg !114
// CHECK:STDOUT:   %.loc19_69.10 = load i8, ptr %.loc19_69.9.discriminant, align 1, !dbg !114
// CHECK:STDOUT:   %.loc19_69.101 = trunc i8 %.loc19_69.10 to i1, !dbg !114
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 false, %.loc19_69.101, !dbg !114
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc19_69.1, label %.loc19_69.2, !dbg !114
// CHECK:STDOUT:
// CHECK:STDOUT: .loc19_69.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc19_69.13.payload = getelementptr inbounds nuw i8, ptr %.loc19_69.1.temp, i64 8, !dbg !114
// CHECK:STDOUT:   %.loc19_69.14.Alt0 = getelementptr inbounds nuw i8, ptr %.loc19_69.13.payload, i64 0, !dbg !114
// CHECK:STDOUT:   %tuple.elem0.loc19_69.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc19_69.14.Alt0, i64 0, !dbg !114
// CHECK:STDOUT:   %.loc19_69.15 = load i32, ptr %tuple.elem0.loc19_69.1.tuple.elem, align 4, !dbg !114
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %args.var.1)
// CHECK:STDOUT:   store i32 %.loc19_69.15, ptr %args.var.1, align 4
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc19_69.1 = call ptr @_ZNSt3__17variantIJidEE7emplaceILm0EJiEEER19__type_pack_elementIXT_EJidEEDpOT0_.carbon_thunk._v(ptr %.loc19_69.4.temp, ptr %args.var.1), !dbg !114
// CHECK:STDOUT:   br label %.loc19_69.3, !dbg !114
// CHECK:STDOUT:
// CHECK:STDOUT: .loc19_69.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc19_69.19.payload = getelementptr inbounds nuw i8, ptr %.loc19_69.1.temp, i64 8, !dbg !114
// CHECK:STDOUT:   %.loc19_69.20.Alt1 = getelementptr inbounds nuw i8, ptr %.loc19_69.19.payload, i64 0, !dbg !114
// CHECK:STDOUT:   %tuple.elem0.loc19_69.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc19_69.20.Alt1, i64 0, !dbg !114
// CHECK:STDOUT:   %.loc19_69.21 = load double, ptr %tuple.elem0.loc19_69.2.tuple.elem, align 8, !dbg !114
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %args.var.2)
// CHECK:STDOUT:   store double %.loc19_69.21, ptr %args.var.2, align 8
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc19_69.2 = call ptr @_ZNSt3__17variantIJidEE7emplaceILm1EJdEEER19__type_pack_elementIXT_EJidEEDpOT0_.carbon_thunk._v(ptr %.loc19_69.4.temp, ptr %args.var.2), !dbg !114
// CHECK:STDOUT:   br label %.loc19_69.3, !dbg !114
// CHECK:STDOUT:
// CHECK:STDOUT: .loc19_69.3:                                      ; preds = %.loc19_69.2, %.loc19_69.1
// CHECK:STDOUT:   %TakeVariant__carbon_thunk.call = call i32 @_Z11TakeVariantNSt3__17variantIJidEEE.carbon_thunk._(ptr %.loc19_69.4.temp), !dbg !115
// CHECK:STDOUT:   ret i32 %TakeVariant__carbon_thunk.call, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z11TakeVariantNSt3__17variantIJidEEE.carbon_thunk._(ptr noundef %v) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.std::__1::variant", align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %v, ptr %v.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %0 = load ptr, ptr %v.addr, align 8, !tbaa !128
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %agg.tmp, ptr align 8 %0, i64 16, i1 false), !tbaa.struct !139
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 0
// CHECK:STDOUT:   %2 = load i64, ptr %1, align 8
// CHECK:STDOUT:   %3 = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 8
// CHECK:STDOUT:   %4 = load i64, ptr %3, align 8
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z11TakeVariantNSt3__17variantIJidEEE(i64 %2, i64 %4)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   store ptr %6, ptr %exn.slot, align 8
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %5, 1
// CHECK:STDOUT:   store i32 %7, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %8 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.3, i64 noundef 77) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #9
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %9 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %10 = extractvalue { ptr, i32 } %9, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %10) #10
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNSt3__17variantIJidEEC1Ev.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !128
// CHECK:STDOUT:   invoke void @_ZNSt3__17variantIJidEEC2Ev(ptr noundef nonnull align 8 dereferenceable(16) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.4, i64 noundef 100) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #9
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #10
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__17variantIJidEE7emplaceILm0EJiEEER19__type_pack_elementIXT_EJidEEDpOT0_.carbon_thunk._v(ptr noundef nonnull align 8 dereferenceable(16) %this, ptr noundef %args) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %args.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !128
// CHECK:STDOUT:   store ptr %args, ptr %args.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !128, !nonnull !72, !align !136
// CHECK:STDOUT:   %1 = load ptr, ptr %args.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %call = invoke noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__17variantIJidEE7emplaceILm0EJiEEER19__type_pack_elementIXT_EJidEEDpOT0_(ptr noundef nonnull align 8 dereferenceable(16) %0, ptr noundef nonnull align 4 dereferenceable(4) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret ptr %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %2 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %2, 0
// CHECK:STDOUT:   store ptr %3, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %2, 1
// CHECK:STDOUT:   store i32 %4, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.5, i64 noundef 100) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #9
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #10
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 8 dereferenceable(8) ptr @_ZNSt3__17variantIJidEE7emplaceILm1EJdEEER19__type_pack_elementIXT_EJidEEDpOT0_.carbon_thunk._v(ptr noundef nonnull align 8 dereferenceable(16) %this, ptr noundef %args) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %args.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !128
// CHECK:STDOUT:   store ptr %args, ptr %args.addr, align 8, !tbaa !135
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !128, !nonnull !72, !align !136
// CHECK:STDOUT:   %1 = load ptr, ptr %args.addr, align 8, !tbaa !135
// CHECK:STDOUT:   %call = call noundef nonnull align 8 dereferenceable(8) ptr @_ZNSt3__17variantIJidEE7emplaceILm1EJdEEER19__type_pack_elementIXT_EJidEEDpOT0_(ptr noundef nonnull align 8 dereferenceable(16) %0, ptr noundef nonnull align 8 dereferenceable(8) %1)
// CHECK:STDOUT:   ret ptr %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAlt0.StdVariant2.CppCompat.Core.d7f06cd99371508c(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !118 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !120
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !120
// CHECK:STDOUT:   %Alt0 = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !120
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !121
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @StdVariant2.val.317.anon, i64 16, i1 false), !dbg !120
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Alt0, align 4, !dbg !120
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Alt0, i64 0, !dbg !121
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !121
// CHECK:STDOUT:   ret void, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAlt1.StdVariant2.CppCompat.Core.d7f06cd99371508c(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, double %_) #0 !dbg !123 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !125
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !125
// CHECK:STDOUT:   %Alt1 = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !125
// CHECK:STDOUT:   %tuple.init = insertvalue { double } poison, double %_, 0, !dbg !125
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @StdVariant2.val.898.anon, i64 16, i1 false), !dbg !125
// CHECK:STDOUT:   store { double } %tuple.init, ptr %Alt1, align 8, !dbg !125
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Alt1, i64 0, !dbg !125
// CHECK:STDOUT:   store double %_, ptr %tuple.elem, align 8, !dbg !125
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local { i64, i64 } @_Z9IntOrHalfi(i32 noundef %n) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.std::__1::variant", align 8
// CHECK:STDOUT:   %n.addr = alloca i32, align 4
// CHECK:STDOUT:   %ref.tmp = alloca double, align 8
// CHECK:STDOUT:   store i32 %n, ptr %n.addr, align 4, !tbaa !62
// CHECK:STDOUT:   call void @_ZNSt3__17variantIJidEEC2Ev(ptr noundef nonnull align 8 dereferenceable(16) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %n.addr, align 4, !tbaa !62
// CHECK:STDOUT:   %cmp = icmp sgt i32 %0, 0
// CHECK:STDOUT:   br i1 %cmp, label %if.then, label %if.else
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %call = call noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__17variantIJidEE7emplaceILm0EJRiEEER19__type_pack_elementIXT_EJidEEDpOT0_(ptr noundef nonnull align 8 dereferenceable(16) %retval, ptr noundef nonnull align 4 dereferenceable(4) %n.addr)
// CHECK:STDOUT:   br label %if.end
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp)
// CHECK:STDOUT:   %1 = load i32, ptr %n.addr, align 4, !tbaa !62
// CHECK:STDOUT:   %conv = sitofp i32 %1 to double
// CHECK:STDOUT:   %mul = fmul double %conv, 5.000000e-01
// CHECK:STDOUT:   store double %mul, ptr %ref.tmp, align 8, !tbaa !132
// CHECK:STDOUT:   %call1 = call noundef nonnull align 8 dereferenceable(8) ptr @_ZNSt3__17variantIJidEE7emplaceILm1EJdEEER19__type_pack_elementIXT_EJidEEDpOT0_(ptr noundef nonnull align 8 dereferenceable(16) %retval, ptr noundef nonnull align 8 dereferenceable(8) %ref.tmp)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp)
// CHECK:STDOUT:   br label %if.end
// CHECK:STDOUT:
// CHECK:STDOUT: if.end:                                           ; preds = %if.else, %if.then
// CHECK:STDOUT:   %2 = load { i64, i64 }, ptr %retval, align 8
// CHECK:STDOUT:   ret { i64, i64 } %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #5 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #10
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZNSt3__17variantIJidEEC2Ev(ptr noundef nonnull align 8 dereferenceable(16) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %index_ = getelementptr inbounds nuw i8, ptr %this1, i64 8
// CHECK:STDOUT:   store i64 0, ptr %index_, align 8, !tbaa !133
// CHECK:STDOUT:   %call = call noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__17variantIJidEE7emplaceILm0EJEEER19__type_pack_elementIXT_EJidEEDpOT0_(ptr noundef nonnull align 8 dereferenceable(16) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__17variantIJidEE7emplaceILm0EJRiEEER19__type_pack_elementIXT_EJidEEDpOT0_(ptr noundef nonnull align 8 dereferenceable(16) %this, ptr noundef nonnull align 4 dereferenceable(4) %args) #7 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %args.addr = alloca ptr, align 8
// CHECK:STDOUT:   %p = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !128
// CHECK:STDOUT:   store ptr %args, ptr %args.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %index_ = getelementptr inbounds nuw i8, ptr %this1, i64 8
// CHECK:STDOUT:   store i64 0, ptr %index_, align 8, !tbaa !133
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p)
// CHECK:STDOUT:   %storage_ = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %arraydecay = getelementptr inbounds i8, ptr %storage_, i64 0
// CHECK:STDOUT:   store ptr %arraydecay, ptr %p, align 8, !tbaa !78
// CHECK:STDOUT:   %0 = load ptr, ptr %args.addr, align 8, !tbaa !78, !nonnull !72, !align !73
// CHECK:STDOUT:   %1 = load i32, ptr %0, align 4, !tbaa !62
// CHECK:STDOUT:   %2 = load ptr, ptr %p, align 8, !tbaa !78
// CHECK:STDOUT:   store i32 %1, ptr %2, align 4, !tbaa !62
// CHECK:STDOUT:   %3 = load ptr, ptr %p, align 8, !tbaa !78
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %p)
// CHECK:STDOUT:   ret ptr %3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef nonnull align 8 dereferenceable(8) ptr @_ZNSt3__17variantIJidEE7emplaceILm1EJdEEER19__type_pack_elementIXT_EJidEEDpOT0_(ptr noundef nonnull align 8 dereferenceable(16) %this, ptr noundef nonnull align 8 dereferenceable(8) %args) #7 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %args.addr = alloca ptr, align 8
// CHECK:STDOUT:   %p = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !128
// CHECK:STDOUT:   store ptr %args, ptr %args.addr, align 8, !tbaa !135
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %index_ = getelementptr inbounds nuw i8, ptr %this1, i64 8
// CHECK:STDOUT:   store i64 1, ptr %index_, align 8, !tbaa !133
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p)
// CHECK:STDOUT:   %storage_ = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %arraydecay = getelementptr inbounds i8, ptr %storage_, i64 0
// CHECK:STDOUT:   store ptr %arraydecay, ptr %p, align 8, !tbaa !135
// CHECK:STDOUT:   %0 = load ptr, ptr %args.addr, align 8, !tbaa !135, !nonnull !72, !align !136
// CHECK:STDOUT:   %1 = load double, ptr %0, align 8, !tbaa !132
// CHECK:STDOUT:   %2 = load ptr, ptr %p, align 8, !tbaa !135
// CHECK:STDOUT:   store double %1, ptr %2, align 8, !tbaa !132
// CHECK:STDOUT:   %3 = load ptr, ptr %p, align 8, !tbaa !135
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %p)
// CHECK:STDOUT:   ret ptr %3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__17variantIJidEE7emplaceILm0EJEEER19__type_pack_elementIXT_EJidEEDpOT0_(ptr noundef nonnull align 8 dereferenceable(16) %this) #7 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %p = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %index_ = getelementptr inbounds nuw i8, ptr %this1, i64 8
// CHECK:STDOUT:   store i64 0, ptr %index_, align 8, !tbaa !133
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p)
// CHECK:STDOUT:   %storage_ = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %arraydecay = getelementptr inbounds i8, ptr %storage_, i64 0
// CHECK:STDOUT:   store ptr %arraydecay, ptr %p, align 8, !tbaa !78
// CHECK:STDOUT:   %0 = load ptr, ptr %p, align 8, !tbaa !78
// CHECK:STDOUT:   store i32 0, ptr %0, align 4, !tbaa !62
// CHECK:STDOUT:   %1 = load ptr, ptr %p, align 8, !tbaa !78
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %p)
// CHECK:STDOUT:   ret ptr %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i64 @_ZNKSt3__17variantIJidEE5indexEv(ptr noundef nonnull align 8 dereferenceable(16) %this) #7 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %index_ = getelementptr inbounds nuw i8, ptr %this1, i64 8
// CHECK:STDOUT:   %0 = load i64, ptr %index_, align 8, !tbaa !133
// CHECK:STDOUT:   ret i64 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__13getILm0EJidEEERK19__type_pack_elementIXT_EJDpT0_EERKNS_7variantIJS3_EEE(ptr noundef nonnull align 8 dereferenceable(16) %v) #7 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %v, ptr %v.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %0 = load ptr, ptr %v.addr, align 8, !tbaa !128, !nonnull !72, !align !136
// CHECK:STDOUT:   %storage_ = getelementptr inbounds nuw i8, ptr %0, i64 0
// CHECK:STDOUT:   %arraydecay = getelementptr inbounds i8, ptr %storage_, i64 0
// CHECK:STDOUT:   ret ptr %arraydecay
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef nonnull align 8 dereferenceable(8) ptr @_ZNSt3__13getILm1EJidEEERK19__type_pack_elementIXT_EJDpT0_EERKNS_7variantIJS3_EEE(ptr noundef nonnull align 8 dereferenceable(16) %v) #7 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %v, ptr %v.addr, align 8, !tbaa !128
// CHECK:STDOUT:   %0 = load ptr, ptr %v.addr, align 8, !tbaa !128, !nonnull !72, !align !136
// CHECK:STDOUT:   %storage_ = getelementptr inbounds nuw i8, ptr %0, i64 0
// CHECK:STDOUT:   %arraydecay = getelementptr inbounds i8, ptr %storage_, i64 0
// CHECK:STDOUT:   ret ptr %arraydecay
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z11TakeVariantNSt3__17variantIJidEEE(i64 %v.coerce0, i64 %v.coerce1) #8 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v = alloca %"class.std::__1::variant", align 8
// CHECK:STDOUT:   %0 = getelementptr inbounds nuw i8, ptr %v, i64 0
// CHECK:STDOUT:   store i64 %v.coerce0, ptr %0, align 8
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw i8, ptr %v, i64 8
// CHECK:STDOUT:   store i64 %v.coerce1, ptr %1, align 8
// CHECK:STDOUT:   %call = call noundef i64 @_ZNKSt3__17variantIJidEE5indexEv(ptr noundef nonnull align 8 dereferenceable(16) %v)
// CHECK:STDOUT:   %conv = trunc i64 %call to i32
// CHECK:STDOUT:   ret i32 %conv
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef nonnull align 4 dereferenceable(4) ptr @_ZNSt3__17variantIJidEE7emplaceILm0EJiEEER19__type_pack_elementIXT_EJidEEDpOT0_(ptr noundef nonnull align 8 dereferenceable(16) %this, ptr noundef nonnull align 4 dereferenceable(4) %args) #7 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %args.addr = alloca ptr, align 8
// CHECK:STDOUT:   %p = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !128
// CHECK:STDOUT:   store ptr %args, ptr %args.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %index_ = getelementptr inbounds nuw i8, ptr %this1, i64 8
// CHECK:STDOUT:   store i64 0, ptr %index_, align 8, !tbaa !133
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p)
// CHECK:STDOUT:   %storage_ = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %arraydecay = getelementptr inbounds i8, ptr %storage_, i64 0
// CHECK:STDOUT:   store ptr %arraydecay, ptr %p, align 8, !tbaa !78
// CHECK:STDOUT:   %0 = load ptr, ptr %args.addr, align 8, !tbaa !78, !nonnull !72, !align !73
// CHECK:STDOUT:   %1 = load i32, ptr %0, align 4, !tbaa !62
// CHECK:STDOUT:   %2 = load ptr, ptr %p, align 8, !tbaa !78
// CHECK:STDOUT:   store i32 %1, ptr %2, align 4, !tbaa !62
// CHECK:STDOUT:   %3 = load ptr, ptr %p, align 8, !tbaa !78
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %p)
// CHECK:STDOUT:   ret ptr %3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 3, 1, 2, 4, 10, 9, 8, 7, 6, 5 }
// CHECK:STDOUT: uselistorder ptr @_CAlt1.StdVariant2.CppCompat.Core.d7f06cd99371508c, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 6, 7, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZNSt3__17variantIJidEEC2Ev, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.end.p0, { 0, 3, 4, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { inlinehint mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #8 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #9 = { noreturn }
// CHECK:STDOUT: attributes #10 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!86}
// CHECK:STDOUT: !llvm.module.flags = !{!79, !80, !81, !82, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!84}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{!10, !10}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !17 = !{!6, !10}
// CHECK:STDOUT: !18 = !DISubroutineType(types: !17)
// CHECK:STDOUT: !31 = !{!10, !6}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !53 = !DIFile(filename: "{{.*}}/prelude/types/cpp/sum.carbon", directory: "")
// CHECK:STDOUT: !59 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !60 = !{!"omnipotent char", !59, i64 0}
// CHECK:STDOUT: !61 = !{!"int", !60, i64 0}
// CHECK:STDOUT: !62 = !{!61, !61, i64 0}
// CHECK:STDOUT: !63 = !{!"any pointer", !60, i64 0}
// CHECK:STDOUT: !72 = !{}
// CHECK:STDOUT: !73 = !{i64 4}
// CHECK:STDOUT: !77 = !{!"p1 int", !63, i64 0}
// CHECK:STDOUT: !78 = !{!77, !77, i64 0}
// CHECK:STDOUT: !79 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !80 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !81 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !82 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !83 = !{!"__libc_errno", !61, i64 0}
// CHECK:STDOUT: !84 = !{!83, !61, i64 0}
// CHECK:STDOUT: !85 = !DIFile(filename: "variant.carbon", directory: "")
// CHECK:STDOUT: !86 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !85, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "H", linkageName: "_CH.Main", scope: null, file: !85, line: 6, type: !9, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !107)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !6)
// CHECK:STDOUT: !97 = !DILocation(line: 7, column: 10, scope: !91)
// CHECK:STDOUT: !98 = !DILocation(line: 7, column: 9, scope: !91)
// CHECK:STDOUT: !99 = !DILocation(line: 8, column: 5, scope: !91)
// CHECK:STDOUT: !102 = !DILocation(line: 9, column: 7, scope: !91)
// CHECK:STDOUT: !103 = !DILocation(line: 11, column: 5, scope: !91)
// CHECK:STDOUT: !105 = !DILocation(line: 12, column: 7, scope: !91)
// CHECK:STDOUT: !106 = !DILocation(line: 7, column: 3, scope: !91)
// CHECK:STDOUT: !107 = !{!92}
// CHECK:STDOUT: !108 = distinct !DISubprogram(name: "K", linkageName: "_CK.Main", scope: null, file: !85, line: 18, type: !18, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !117)
// CHECK:STDOUT: !109 = !DILocalVariable(arg: 1, scope: !108, type: !10)
// CHECK:STDOUT: !114 = !DILocation(line: 19, column: 26, scope: !108)
// CHECK:STDOUT: !115 = !DILocation(line: 19, column: 10, scope: !108)
// CHECK:STDOUT: !116 = !DILocation(line: 19, column: 3, scope: !108)
// CHECK:STDOUT: !117 = !{!109}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "Alt0", linkageName: "_CAlt0.StdVariant2.CppCompat.Core.d7f06cd99371508c", scope: null, file: !53, line: 39, type: !32, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !122)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !6)
// CHECK:STDOUT: !120 = !DILocation(line: 39, column: 1, scope: !118)
// CHECK:STDOUT: !121 = !DILocation(line: 40, column: 18, scope: !118)
// CHECK:STDOUT: !122 = !{!119}
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "Alt1", linkageName: "_CAlt1.StdVariant2.CppCompat.Core.d7f06cd99371508c", scope: null, file: !53, line: 39, type: !16, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !126)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 1, scope: !123, type: !10)
// CHECK:STDOUT: !125 = !DILocation(line: 39, column: 1, scope: !123)
// CHECK:STDOUT: !126 = !{!124}
// CHECK:STDOUT: !127 = !{!"p1 _ZTSNSt3__17variantIJidEEE", !63, i64 0}
// CHECK:STDOUT: !128 = !{!127, !127, i64 0}
// CHECK:STDOUT: !129 = !{!"long", !60, i64 0}
// CHECK:STDOUT: !130 = !{!"_ZTSNSt3__17variantIJidEEE", !60, i64 0, !129, i64 8}
// CHECK:STDOUT: !131 = !{!"double", !60, i64 0}
// CHECK:STDOUT: !132 = !{!131, !131, i64 0}
// CHECK:STDOUT: !133 = !{!130, !129, i64 8}
// CHECK:STDOUT: !134 = !{!"p1 double", !63, i64 0}
// CHECK:STDOUT: !135 = !{!134, !134, i64 0}
// CHECK:STDOUT: !136 = !{i64 8}
// CHECK:STDOUT: !137 = !{!60, !60, i64 0}
// CHECK:STDOUT: !138 = !{!129, !129, i64 0}
// CHECK:STDOUT: !139 = !{i64 0, i64 8, !137, i64 8, i64 8, !138}
// CHECK:STDOUT:
