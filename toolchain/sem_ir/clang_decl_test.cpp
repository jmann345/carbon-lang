// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/sem_ir/clang_decl.h"

#include <gtest/gtest.h>

#include <memory>
#include <utility>

#include "clang/AST/ASTContext.h"
#include "clang/AST/Decl.h"
#include "clang/Frontend/ASTUnit.h"
#include "clang/Tooling/Tooling.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/StringRef.h"
#include "llvm/Support/Casting.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::SemIR {
namespace {

// The only entity of some C++ code, mapped to Carbon.
struct ImportedEntity {
  // Owns the declarations.
  std::unique_ptr<clang::ASTUnit> ast;
  // The declarations of the entity, in the order of the code.
  llvm::SmallVector<clang::Decl*> redecls;
  ClangDecl clang_decl;
};

// Parses `code` and maps its entity from the last declaration. All the
// declarations in `code` must be of that entity.
auto Import(llvm::StringRef code) -> ImportedEntity {
  auto ast = clang::tooling::buildASTFromCode(code);
  llvm::SmallVector<clang::Decl*> redecls;
  for (auto* decl : ast->getASTContext().getTranslationUnitDecl()->decls()) {
    if (!decl->isImplicit() && !llvm::isa<clang::TemplateDecl>(decl)) {
      redecls.push_back(decl);
    }
  }
  auto key = ClangDeclKey::ForNonFunctionDecl(redecls.back());
  return {.ast = std::move(ast),
          .redecls = std::move(redecls),
          .clang_decl = {.key = key, .inst_id = InstId::None}};
}

TEST(ClangDeclTest, ClassDefinitionAfterDeclaration) {
  auto entity = Import("struct C; struct C { int n; }; struct C;");
  ASSERT_EQ(entity.redecls.size(), 3U);
  EXPECT_EQ(entity.clang_decl.key.decl, entity.redecls[0]);
  EXPECT_EQ(entity.clang_decl.decl(), entity.redecls[1]);
}

TEST(ClangDeclTest, EnumDefinitionAfterDeclaration) {
  auto entity = Import("enum E : int; enum E : int { Enumerator };");
  ASSERT_EQ(entity.redecls.size(), 2U);
  EXPECT_EQ(entity.clang_decl.key.decl, entity.redecls[0]);
  EXPECT_EQ(entity.clang_decl.decl(), entity.redecls[1]);
}

TEST(ClangDeclTest, SpecializationDefinitionAfterDeclaration) {
  auto entity = Import(R"cpp(
    template <typename T>
    struct Template;
    template <>
    struct Template<int>;
    template <>
    struct Template<int> {
      int n;
    };
  )cpp");
  ASSERT_EQ(entity.redecls.size(), 2U);
  EXPECT_EQ(entity.clang_decl.key.decl, entity.redecls[0]);
  EXPECT_EQ(entity.clang_decl.decl(), entity.redecls[1]);
}

TEST(ClangDeclTest, IncompleteClass) {
  auto entity = Import("struct C; struct C;");
  ASSERT_EQ(entity.redecls.size(), 2U);
  EXPECT_EQ(entity.clang_decl.key.decl, entity.redecls[0]);
  EXPECT_EQ(entity.clang_decl.decl(), entity.redecls[0]);
}

TEST(ClangDeclTest, Variable) {
  auto entity = Import("extern int v; int v = 1;");
  ASSERT_EQ(entity.redecls.size(), 2U);
  EXPECT_EQ(entity.clang_decl.key.decl, entity.redecls[0]);
  EXPECT_EQ(entity.clang_decl.decl(), entity.redecls[0]);
}

}  // namespace
}  // namespace Carbon::SemIR
