// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/sem_ir/clang_decl.h"

#include <gtest/gtest.h>

#include <memory>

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

class ClangDeclTest : public ::testing::Test {
 protected:
  // Parses `code` and maps its only entity from its last declaration. All the
  // declarations in `code` must be of that entity.
  auto Import(llvm::StringRef code) -> ClangDecl {
    ast_ = clang::tooling::buildASTFromCode(code);
    decls_.clear();
    for (auto* decl : ast_->getASTContext().getTranslationUnitDecl()->decls()) {
      if (!decl->isImplicit() && !llvm::isa<clang::TemplateDecl>(decl)) {
        decls_.push_back(decl);
      }
    }
    return {.key = ClangDeclKey::ForNonFunctionDecl(decls_.back()),
            .inst_id = InstId::None};
  }

  std::unique_ptr<clang::ASTUnit> ast_;
  llvm::SmallVector<clang::Decl*> decls_;
};

TEST_F(ClangDeclTest, ClassDefinitionAfterDeclaration) {
  auto clang_decl = Import("struct C; struct C { int n; }; struct C;");
  ASSERT_EQ(decls_.size(), 3U);
  EXPECT_EQ(clang_decl.key.decl, decls_[0]);
  EXPECT_EQ(clang_decl.decl(), decls_[1]);
}

TEST_F(ClangDeclTest, EnumDefinitionAfterDeclaration) {
  auto clang_decl = Import("enum E : int; enum E : int { Enumerator };");
  ASSERT_EQ(decls_.size(), 2U);
  EXPECT_EQ(clang_decl.key.decl, decls_[0]);
  EXPECT_EQ(clang_decl.decl(), decls_[1]);
}

TEST_F(ClangDeclTest, SpecializationDefinitionAfterDeclaration) {
  auto clang_decl = Import(R"cpp(
    template <typename T>
    struct Template;
    template <>
    struct Template<int>;
    template <>
    struct Template<int> {
      int n;
    };
  )cpp");
  ASSERT_EQ(decls_.size(), 2U);
  EXPECT_EQ(clang_decl.key.decl, decls_[0]);
  EXPECT_EQ(clang_decl.decl(), decls_[1]);
}

TEST_F(ClangDeclTest, IncompleteClass) {
  auto clang_decl = Import("struct C; struct C;");
  ASSERT_EQ(decls_.size(), 2U);
  EXPECT_EQ(clang_decl.key.decl, decls_[0]);
  EXPECT_EQ(clang_decl.decl(), decls_[0]);
}

TEST_F(ClangDeclTest, Variable) {
  auto clang_decl = Import("extern int v; int v = 1;");
  ASSERT_EQ(decls_.size(), 2U);
  EXPECT_EQ(clang_decl.key.decl, decls_[0]);
  EXPECT_EQ(clang_decl.decl(), decls_[0]);
}

}  // namespace
}  // namespace Carbon::SemIR
