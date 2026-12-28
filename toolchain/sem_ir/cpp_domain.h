// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_SEM_IR_CPP_DOMAIN_H_
#define CARBON_TOOLCHAIN_SEM_IR_CPP_DOMAIN_H_

#include <memory>
#include <optional>
#include <tuple>
#include <utility>

#include "common/check.h"
#include "common/hashing.h"
#include "common/map.h"
#include "llvm/ADT/ArrayRef.h"
#include "llvm/ADT/StringMap.h"
#include "toolchain/sem_ir/ids.h"

namespace clang {
class CodeGenerator;
class CompilerInstance;
class Decl;
class DeclContext;
class IdentifierInfo;
class Module;
class NamespaceDecl;
class Parser;
}  // namespace clang

namespace llvm {
class LLVMContext;
}  // namespace llvm

namespace Carbon::SemIR {

// An input Carbon file and its CheckIRId for C++ domain code generation.
struct CppInputFile {
  // The ID used to identify this file within SemIR.
  CheckIRId check_ir_id;
  // The Carbon source filename for this input.
  llvm::StringRef filename;
  // Whether this input IR will be lowered. If not, we don't need to build a
  // Clang CodeGenerator for it.
  bool is_lowered;
};

class File;

// The C++ declarations of the Carbon entities that a program exports to C++.
// All files that are lowered into one module use the same ones, whichever file
// asked first. `ClangDeclStore` has the instructions that one file maps them
// to.
class ExportedDeclStore {
 public:
  // A Carbon entity: its first declaration, in the file with that declaration.
  // An impl has one C++ declaration for each `operator_kind` that it gives its
  // class.
  struct Entity {
    const File* file;
    InstId inst_id;
    int32_t operator_kind = 0;

    friend auto operator==(const Entity&, const Entity&) -> bool = default;
    friend auto CarbonHashValue(const Entity& value) -> HashCode {
      return HashValue(
          std::tuple{value.file, value.inst_id.index, value.operator_kind});
    }
  };

  auto Add(Entity entity, clang::Decl* decl) -> void {
    decls_.Insert(entity, decl);
    entities_.Insert(decl, entity);
  }
  auto Lookup(Entity entity) const -> clang::Decl* {
    auto result = decls_.Lookup(entity);
    return result ? result.value() : nullptr;
  }
  auto Lookup(clang::Decl* decl) const -> std::optional<Entity> {
    auto result = entities_.Lookup(decl);
    return result ? std::optional(result.value()) : std::nullopt;
  }

  // The file that completed an exported class. Its fields and their layout are
  // known there.
  auto SetCompletingFile(const clang::Decl* class_decl, const File* file)
      -> void {
    completing_files_.Insert(class_decl, file);
  }
  auto GetCompletingFile(const clang::Decl* class_decl) const -> const File* {
    auto result = completing_files_.Lookup(class_decl);
    return result ? result.value() : nullptr;
  }

 private:
  Map<Entity, clang::Decl*> decls_;
  Map<clang::Decl*, Entity> entities_;
  Map<const clang::Decl*, const File*> completing_files_;
};

// A C++ compilation domain, including a live Clang instance that can be used to
// parse more code into that domain. May be shared across multiple Carbon files.
class CppDomain {
 public:
  // A map from parent context and namespace name to semantic namespace, for
  // cross-file deduplication of exported packages and namespaces. We use the
  // same semantic C++ namespace for the same Carbon package and namespace path
  // in every file.
  using SemanticNamespacesMap =
      Map<std::pair<clang::DeclContext*, clang::IdentifierInfo*>,
          clang::NamespaceDecl*>;

  explicit CppDomain(std::shared_ptr<clang::CompilerInstance> clang_instance,
                     std::unique_ptr<clang::Parser> parser,
                     llvm::ArrayRef<CppInputFile> inputs,
                     llvm::ArrayRef<clang::CodeGenerator*> code_generators,
                     llvm::LLVMContext* llvm_context, bool single_module);
  ~CppDomain();

  auto clang_instance() const -> clang::CompilerInstance& {
    return *clang_instance_;
  }
  auto clang_instance_ptr() const -> std::shared_ptr<clang::CompilerInstance> {
    return clang_instance_;
  }
  auto parser() const -> clang::Parser& { return *parser_; }
  auto llvm_context() const -> llvm::LLVMContext* { return llvm_context_; }

  auto GetCodeGenerator(CheckIRId check_ir_id) const -> clang::CodeGenerator* {
    auto res = code_generators_.Lookup(check_ir_id);
    CARBON_CHECK(res, "No CodeGenerator found for CheckIRId {0}", check_ir_id);
    return res.value();
  }

  auto file_modules() -> Map<CheckIRId, clang::Module*>& { return modules_; }
  auto header_modules() -> llvm::StringMap<clang::Module*>& {
    return header_modules_;
  }
  auto carbon_namespace() const -> clang::NamespaceDecl* {
    return carbon_namespace_;
  }
  auto set_carbon_namespace(clang::NamespaceDecl* carbon_namespace) -> void {
    carbon_namespace_ = carbon_namespace;
  }
  auto semantic_namespaces() -> SemanticNamespacesMap& {
    return semantic_namespaces_;
  }
  // Returns the declarations that the files of this domain share, or nullptr if
  // each file has its own.
  auto exported_decls() -> ExportedDeclStore* {
    return single_module_ ? &exported_decls_ : nullptr;
  }

 private:
  std::shared_ptr<clang::CompilerInstance> clang_instance_;
  std::unique_ptr<clang::Parser> parser_;
  Map<CheckIRId, clang::CodeGenerator*> code_generators_;
  Map<CheckIRId, clang::Module*> modules_;
  llvm::StringMap<clang::Module*> header_modules_;
  clang::NamespaceDecl* carbon_namespace_ = nullptr;
  SemanticNamespacesMap semantic_namespaces_;
  ExportedDeclStore exported_decls_;
  llvm::LLVMContext* llvm_context_ = nullptr;
  bool single_module_;
};

}  // namespace Carbon::SemIR

#endif  // CARBON_TOOLCHAIN_SEM_IR_CPP_DOMAIN_H_
