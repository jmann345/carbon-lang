// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_CONTEXT_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_CONTEXT_H_

#include <memory>

#include "clang/Basic/SourceLocation.h"
#include "common/check.h"
#include "common/map.h"
#include "llvm/ADT/SmallPtrSet.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/cpp/diagnostic_listener.h"
#include "toolchain/sem_ir/cpp_domain.h"
#include "toolchain/sem_ir/ids.h"

namespace clang {
class ASTContext;
class CompilerInstance;
class FunctionDecl;
class MangleContext;
class NamespaceDecl;
class Parser;
class Sema;
}  // namespace clang

namespace Carbon::Check {

// Context for C++ code during check.
//
// This stores state for a Clang AST and Sema, as well as any additional
// information needed to perform mapping between Carbon and C++ types,
// declarations, and similar values.
class CppContext {
 public:
  explicit CppContext(SemIR::CppDomain& domain,
                      std::unique_ptr<CppDiagnosticListener> listener);
  ~CppContext();

  auto ast_context() -> clang::ASTContext&;
  auto sema() -> clang::Sema&;
  auto parser() -> clang::Parser& { return domain_->parser(); }

  auto domain() -> SemIR::CppDomain& { return *domain_; }
  auto domain() const -> const SemIR::CppDomain& { return *domain_; }

  auto clang_mangle_context() -> clang::MangleContext&;

  auto carbon_file_locations() -> llvm::SmallVector<clang::SourceLocation>& {
    return carbon_file_locations_;
  }

  auto carbon_lookup_namespace() const -> clang::NamespaceDecl* {
    return carbon_lookup_namespace_;
  }
  void set_carbon_lookup_namespace(clang::NamespaceDecl* decl) {
    carbon_lookup_namespace_ = decl;
  }

  auto lookup_namespaces() -> Map<SemIR::NameScopeId, clang::NamespaceDecl*>& {
    return lookup_namespaces_;
  }

  auto placement_new_decl() const -> clang::FunctionDecl* {
    return placement_new_decl_;
  }
  void set_placement_new_decl(clang::FunctionDecl* decl) {
    placement_new_decl_ = decl;
  }

  auto cxa_current_primary_exception_decl() const -> clang::FunctionDecl* {
    return cxa_current_primary_exception_decl_;
  }
  void set_cxa_current_primary_exception_decl(clang::FunctionDecl* decl) {
    cxa_current_primary_exception_decl_ = decl;
  }

  auto boundary_write_decl() const -> clang::FunctionDecl* {
    return boundary_write_decl_;
  }
  void set_boundary_write_decl(clang::FunctionDecl* decl) {
    boundary_write_decl_ = decl;
  }

  // Tracks active Carbon-initiated C++ operator/impl lookups so Clang's
  // external AST source does not export Carbon operators back into Carbon's
  // own C++ operator lookup.
  auto is_in_cpp_operator_lookup() const -> bool {
    return cpp_operator_lookup_depth_ > 0;
  }
  auto enter_cpp_operator_lookup() -> void { ++cpp_operator_lookup_depth_; }
  auto exit_cpp_operator_lookup() -> void {
    CARBON_CHECK(cpp_operator_lookup_depth_ > 0);
    --cpp_operator_lookup_depth_;
  }

  // Canonical `clang::FunctionDecl*`s synthesized for exported Carbon operator
  // impls, excluded from Carbon's own C++ operator overload resolution.
  auto exported_carbon_operators()
      -> llvm::SmallPtrSet<const clang::FunctionDecl*, 16>& {
    return exported_carbon_operators_;
  }
  auto exported_carbon_operators() const
      -> const llvm::SmallPtrSet<const clang::FunctionDecl*, 16>& {
    return exported_carbon_operators_;
  }

 private:
  // The C++ compilation domain.
  SemIR::CppDomain* domain_;

  // The per-file lookup-only `::Carbon` namespace and child namespaces.
  // These are only used for C++ name lookup within this Carbon file, and are
  // never used as the parent `DeclContext` for exported Carbon entities.
  clang::NamespaceDecl* carbon_lookup_namespace_ = nullptr;
  Map<SemIR::NameScopeId, clang::NamespaceDecl*> lookup_namespaces_;

  // TODO: All of the below state that is not specific to a particular
  // Check::Context or SemIR::File should be moved into CppDomain.

  // Per-Carbon-file start locations for corresponding Clang source buffers.
  // Owned and managed by code in location.cpp.
  llvm::SmallVector<clang::SourceLocation> carbon_file_locations_;

  // The Clang mangle context for the target in the ASTContext.
  std::unique_ptr<clang::MangleContext> clang_mangle_context_;

  // The cached placement new function declaration.
  clang::FunctionDecl* placement_new_decl_ = nullptr;

  // The cached `extern "C" void* __cxa_current_primary_exception() noexcept`
  // declaration used by catching thunks (thunk.cpp).
  clang::FunctionDecl* cxa_current_primary_exception_decl_ = nullptr;

  // The cached `__carbon_boundary_write` declaration (POSIX `write(2)` under a
  // distinct identifier) used by the fenced thunks' boundary diagnostic
  // (thunk.cpp).
  clang::FunctionDecl* boundary_write_decl_ = nullptr;

  // Listener for Clang diagnostics while checking this Carbon context.
  std::unique_ptr<CppDiagnosticListener> diagnostic_listener_;

  // Nesting depth of Carbon-initiated C++ operator/impl lookups.
  int cpp_operator_lookup_depth_ = 0;

  // Canonical decls of C++ operator methods synthesized from Carbon impls.
  llvm::SmallPtrSet<const clang::FunctionDecl*, 16> exported_carbon_operators_;
};

// RAII guard marking a Carbon-initiated C++ operator/impl lookup scope.
class ScopedCppOperatorLookup {
 public:
  explicit ScopedCppOperatorLookup(CppContext* cpp_context)
      : cpp_context_(cpp_context) {
    if (cpp_context_) {
      cpp_context_->enter_cpp_operator_lookup();
    }
  }
  ~ScopedCppOperatorLookup() {
    if (cpp_context_) {
      cpp_context_->exit_cpp_operator_lookup();
    }
  }

  ScopedCppOperatorLookup(const ScopedCppOperatorLookup&) = delete;
  auto operator=(const ScopedCppOperatorLookup&)
      -> ScopedCppOperatorLookup& = delete;

 private:
  CppContext* cpp_context_;
};

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_CONTEXT_H_
