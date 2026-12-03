// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_CONTEXT_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_CONTEXT_H_

#include <cstdint>
#include <memory>

#include "clang/Basic/SourceLocation.h"
#include "common/check.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/cpp/diagnostic_listener.h"
#include "toolchain/sem_ir/cpp_domain.h"
#include "toolchain/sem_ir/ids.h"

namespace clang {
class ASTContext;
class CompilerInstance;
class FunctionDecl;
class FunctionTemplateDecl;
class MangleContext;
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

  // Descriptor for a hidden helper `FunctionTemplateDecl` backing an exported
  // C++20 `concept` representing a Carbon facet type, generic interface, or
  // generic named constraint.
  struct ExportedConceptTarget {
    enum class Kind : uint8_t {
      FacetType,
      GenericInterface,
      GenericNamedConstraint,
    };

    Kind kind;
    SemIR::LocId loc_id;
    SemIR::ConstantId facet_type_const_id = SemIR::ConstantId::None;
    SemIR::InterfaceId interface_id = SemIR::InterfaceId::None;
    SemIR::NamedConstraintId named_constraint_id =
        SemIR::NamedConstraintId::None;
    SemIR::GenericId generic_id = SemIR::GenericId::None;
  };

  auto RegisterExportedConceptHelper(
      const clang::FunctionTemplateDecl* helper_decl,
      ExportedConceptTarget target) -> void {
    exported_concept_helpers_.insert({helper_decl, target});
  }

  auto LookupExportedConceptHelper(
      const clang::FunctionTemplateDecl* helper_decl) const
      -> const ExportedConceptTarget* {
    auto it = exported_concept_helpers_.find(helper_decl);
    return it == exported_concept_helpers_.end() ? nullptr : &it->second;
  }

 private:
  // The C++ compilation domain.
  SemIR::CppDomain* domain_;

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

  // Map from hidden concept-evaluation helper templates to the Carbon facet
  // type / generic interface / generic named constraint they evaluate.
  llvm::DenseMap<const clang::FunctionTemplateDecl*, ExportedConceptTarget>
      exported_concept_helpers_;

  // Listener for Clang diagnostics while checking this Carbon context.
  std::unique_ptr<CppDiagnosticListener> diagnostic_listener_;
};

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_CONTEXT_H_
