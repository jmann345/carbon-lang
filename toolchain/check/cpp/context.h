// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_CONTEXT_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_CONTEXT_H_

#include <memory>

#include "clang/Basic/SourceLocation.h"
#include "common/check.h"
#include "common/map.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/DenseSet.h"
#include "llvm/ADT/SmallVector.h"
#include "clang/AST/DeclarationName.h"
#include "toolchain/check/cpp/diagnostic_listener.h"
#include "toolchain/sem_ir/cpp_domain.h"
#include "toolchain/sem_ir/ids.h"

namespace clang {
class ASTContext;
class CompilerInstance;
class CXXDestructorDecl;
class FunctionDecl;
class FunctionTemplateDecl;
class MangleContext;
class NamespaceDecl;
class Parser;
class Sema;
class UsingShadowDecl;
}  // namespace clang

namespace Carbon::Check {

// Context for C++ code during check.
//
// This stores state for a Clang AST and Sema, as well as any additional
// information needed to perform mapping between Carbon and C++ types,
// declarations, and similar values.
class CppContext {
 public:
  // The Carbon facet type that the helper of an exported C++20 concept checks.
  struct ConceptHelper {
    SemIR::LocId loc_id;
    SemIR::ConstantId facet_type_const_id;
  };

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

  // The per-file namespace in which C++ code of this file finds the operators
  // that this file implements for the classes of other files.
  auto operator_namespace() const -> clang::NamespaceDecl* {
    return operator_namespace_;
  }
  void set_operator_namespace(clang::NamespaceDecl* decl) {
    operator_namespace_ = decl;
  }

  // The function of each exported impl and operator.
  auto operator_exports()
      -> llvm::DenseMap<std::pair<int32_t, int>, clang::FunctionDecl*>& {
    return operator_exports_;
  }
  auto operator_functions() -> llvm::DenseSet<const clang::FunctionDecl*>& {
    return operator_functions_;
  }

  // The declarations in `operator_namespace` of functions from elsewhere.
  auto operators_of_file()
      -> llvm::DenseMap<const clang::FunctionDecl*, clang::UsingShadowDecl*>& {
    return operators_of_file_;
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

  auto concept_helpers()
      -> llvm::DenseMap<const clang::FunctionTemplateDecl*, ConceptHelper>& {
    return concept_helpers_;
  }

  auto pending_destructors() -> llvm::SmallVector<clang::CXXDestructorDecl*>& {
    return pending_destructors_;
  }

  // The operators that this file found in exported classes. Another file can see
  // other impls, so it asks again.
  auto exported_operator_lookups()
      -> llvm::SmallVector<
          std::pair<clang::DeclContext*, clang::DeclarationName>>& {
    return exported_operator_lookups_;
  }

  auto boundary_write_decl() const -> clang::FunctionDecl* {
    return boundary_write_decl_;
  }
  void set_boundary_write_decl(clang::FunctionDecl* decl) {
    boundary_write_decl_ = decl;
  }

 private:
  // The C++ compilation domain.
  SemIR::CppDomain* domain_;

  // The per-file lookup-only `::Carbon` namespace and child namespaces.
  // These are only used for C++ name lookup within this Carbon file, and are
  // never used as the parent `DeclContext` for exported Carbon entities.
  clang::NamespaceDecl* carbon_lookup_namespace_ = nullptr;
  Map<SemIR::NameScopeId, clang::NamespaceDecl*> lookup_namespaces_;

  clang::NamespaceDecl* operator_namespace_ = nullptr;
  llvm::DenseMap<std::pair<int32_t, int>, clang::FunctionDecl*>
      operator_exports_;
  llvm::DenseSet<const clang::FunctionDecl*> operator_functions_;
  llvm::DenseMap<const clang::FunctionDecl*, clang::UsingShadowDecl*>
      operators_of_file_;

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

  // The helpers of exported C++20 concepts (export.cpp), keyed by helper.
  llvm::DenseMap<const clang::FunctionTemplateDecl*, ConceptHelper>
      concept_helpers_;

  // Destructors of Carbon classes, to be defined once the C++ code is complete
  // (generate_ast.cpp).
  llvm::SmallVector<clang::CXXDestructorDecl*> pending_destructors_;

  llvm::SmallVector<std::pair<clang::DeclContext*, clang::DeclarationName>>
      exported_operator_lookups_;

  // Listener for Clang diagnostics while checking this Carbon context.
  std::unique_ptr<CppDiagnosticListener> diagnostic_listener_;
};

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_CONTEXT_H_
