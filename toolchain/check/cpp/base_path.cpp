// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/base_path.h"

#include "clang/AST/ASTConsumer.h"
#include "clang/AST/ASTContext.h"
#include "clang/AST/CXXInheritance.h"
#include "clang/AST/DeclCXX.h"
#include "clang/AST/Mangle.h"
#include "clang/Sema/Sema.h"
#include "common/raw_string_ostream.h"
#include "llvm/ADT/STLExtras.h"
#include "toolchain/check/context.h"
#include "toolchain/check/cpp/context.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/location.h"
#include "toolchain/check/type_completion.h"

namespace Carbon::Check {

// Finds the `base` field of the layout of the C++ class `derived_type_id` whose
// type is `base_type_id`, and returns its position, or `None` when there is no
// such field, as for a base whose type import did not map.
static auto TryFindCppBaseField(Context& context, SemIR::LocId loc_id,
                                SemIR::TypeId derived_type_id,
                                SemIR::TypeId base_type_id)
    -> SemIR::ElementIndex {
  if (!TryToCompleteType(context, derived_type_id, loc_id)) {
    return SemIR::ElementIndex::None;
  }
  auto class_type = context.types().GetAs<SemIR::ClassType>(derived_type_id);
  auto repr_id = context.classes()
                     .Get(class_type.class_id)
                     .GetObjectRepr(context.sem_ir(), class_type.specific_id);
  auto layout = context.types().TryGetAs<SemIR::CustomLayoutType>(repr_id);
  if (!layout) {
    return SemIR::ElementIndex::None;
  }
  for (auto [i, field] :
       llvm::enumerate(context.struct_type_fields().Get(layout->fields_id))) {
    if (field.name_id == SemIR::NameId::Base &&
        context.types().GetTypeIdForTypeInstId(field.type_inst_id) ==
            base_type_id) {
      return SemIR::ElementIndex(i);
    }
  }
  return SemIR::ElementIndex::None;
}

auto TryAppendCppBasePath(Context& context, SemIR::LocId loc_id,
                          SemIR::TypeId derived_type_id,
                          SemIR::TypeId base_type_id, InheritancePath& path)
    -> SemIR::TypeId {
  auto* derived_decl = GetImportedCppRecordDecl(context, derived_type_id);
  auto* base_decl = GetImportedCppRecordDecl(context, base_type_id);
  if (!derived_decl || !base_decl ||
      !TryToCompleteType(context, derived_type_id, loc_id)) {
    return SemIR::TypeId::None;
  }
  derived_decl = derived_decl->getDefinition();
  if (!derived_decl) {
    return SemIR::TypeId::None;
  }

  clang::CXXBasePaths paths(/*FindAmbiguities=*/true, /*RecordPaths=*/true,
                            /*DetectVirtual=*/false);
  if (!derived_decl->isDerivedFrom(base_decl, paths) ||
      paths.isAmbiguous(context.ast_context().getCanonicalTagType(base_decl))) {
    return SemIR::TypeId::None;
  }

  // A base that is not ambiguous has one subobject. When more than one path
  // reaches it, they meet at a virtual base, so every path has a virtual step
  // and checking the first is enough.
  const auto& front = paths.front();
  if (llvm::any_of(front, [](const clang::CXXBasePathElement& element) {
        return element.Base->isVirtual();
      })) {
    // The position of a virtual base depends on the complete object, so a C++
    // function converts, from `derived_type_id` to `base_type_id`. C++ allows
    // the implicit conversion when the base is accessible through some path,
    // the most accessible one, and Sema would diagnose it inside that function
    // otherwise. A Carbon class exported to C++ on a path is not supported.
    // The check is only as complete as the paths Clang records: where it
    // records only some paths to `base_type_id`, such as for a base above a
    // virtual base that two paths share, a public path it skipped is not
    // seen, and the conversion is rejected though C++ allows it.
    auto is_public = [](const clang::CXXBasePath& base_path) {
      return base_path.Access == clang::AS_public;
    };
    auto is_imported = [&](const clang::CXXBasePathElement& element) {
      return IsImportedCppRecord(
          context,
          ImportCppType(context, loc_id, element.Base->getType()).type_id);
    };
    if (!llvm::any_of(paths, is_public) ||
        !llvm::all_of(paths, [&](const clang::CXXBasePath& base_path) {
          return llvm::all_of(base_path, is_imported);
        })) {
      return SemIR::TypeId::None;
    }
    path.push_back({.derived_type_id = derived_type_id,
                    .index = SemIR::ElementIndex::None,
                    .base_type_id = base_type_id});
    return base_type_id;
  }

  auto step_type_id = derived_type_id;
  for (const auto& element : front) {
    if (!IsImportedCppRecord(context, step_type_id)) {
      // A Carbon class exported to C++. The caller follows its `base`
      // declaration from here.
      return step_type_id;
    }
    auto next_type_id =
        ImportCppType(context, loc_id, element.Base->getType()).type_id;
    auto index =
        TryFindCppBaseField(context, loc_id, step_type_id, next_type_id);
    if (!index.has_value()) {
      return SemIR::TypeId::None;
    }
    path.push_back({.derived_type_id = step_type_id,
                    .index = index,
                    .base_type_id = next_type_id});
    step_type_id = next_type_id;
  }
  return step_type_id;
}

// Returns the _Nonnull-qualified pointer type that points to `pointee_type`.
static auto GetNonnullPointerType(clang::ASTContext& ast_context,
                                  clang::QualType pointee_type)
    -> clang::QualType {
  auto pointer_type = ast_context.getPointerType(pointee_type);
  return ast_context.getAttributedType(clang::NullabilityKind::NonNull,
                                       pointer_type, pointer_type);
}

// Builds `inline Base* _Nonnull F(Derived* _Nonnull p) noexcept { return p; }`
// with internal linkage, or returns null if Clang rejects its body.
static auto BuildCppUpcastFunctionDecl(Context& context,
                                       clang::SourceLocation clang_loc,
                                       clang::CXXRecordDecl* derived_decl,
                                       clang::CXXRecordDecl* base_decl)
    -> clang::FunctionDecl* {
  clang::ASTContext& ast_context = context.ast_context();
  auto derived_type = ast_context.getCanonicalTagType(derived_decl);
  auto base_type = ast_context.getCanonicalTagType(base_decl);
  auto param_type = GetNonnullPointerType(ast_context, derived_type);
  auto return_type = GetNonnullPointerType(ast_context, base_type);
  auto ext_proto_info = clang::FunctionProtoType::ExtProtoInfo();
  ext_proto_info.ExceptionSpec.Type = clang::EST_BasicNoexcept;
  auto function_type =
      ast_context.getFunctionType(return_type, {param_type}, ext_proto_info);

  clang::DeclContext* decl_context = ast_context.getTranslationUnitDecl();
  auto* function_decl = clang::FunctionDecl::Create(
      ast_context, decl_context, clang_loc, clang_loc,
      &ast_context.Idents.get("__carbon_upcast"), function_type,
      /*TInfo=*/nullptr, clang::SC_None, /*UsesFPIntrin=*/false,
      /*isInlineSpecified=*/true);
  decl_context->addDecl(function_decl);
  auto* param = clang::ParmVarDecl::Create(
      ast_context, function_decl, clang_loc, clang_loc,
      &ast_context.Idents.get("p"), param_type, /*TInfo=*/nullptr,
      clang::SC_None, /*DefArg=*/nullptr);
  function_decl->setParams({param});
  function_decl->addAttr(clang::AlwaysInlineAttr::CreateImplicit(ast_context));
  function_decl->addAttr(
      clang::InternalLinkageAttr::CreateImplicit(ast_context));

  // Name it `<derived>.to.<base>.carbon_upcast` after the mangled class types.
  RawStringOstream name;
  auto& mangle_context = context.cpp_context()->clang_mangle_context();
  mangle_context.mangleCanonicalTypeName(derived_type, name);
  name << ".to.";
  mangle_context.mangleCanonicalTypeName(base_type, name);
  name << ".carbon_upcast";
  function_decl->addAttr(clang::AsmLabelAttr::CreateImplicit(
      ast_context, name.TakeStr(), clang_loc));
  function_decl->setTypeSourceInfo(
      ast_context.getTrivialTypeSourceInfo(function_type, clang_loc));

  clang::Sema& sema = context.clang_sema();
  clang::Sema::ContextRAII context_raii(sema, function_decl);
  sema.ActOnStartOfFunctionDef(nullptr, function_decl);
  auto* param_ref =
      sema.BuildDeclRefExpr(param, param_type, clang::VK_LValue, clang_loc);
  auto return_stmt = sema.BuildReturnStmt(clang_loc, param_ref);
  clang::Stmt* body = nullptr;
  if (return_stmt.isUsable()) {
    body = clang::CompoundStmt::Create(ast_context, {return_stmt.get()},
                                       clang::FPOptionsOverride(), clang_loc,
                                       clang_loc);
  }
  sema.ActOnFinishFunctionBody(function_decl, body);
  if (!body) {
    return nullptr;
  }
  sema.getASTConsumer().HandleTopLevelDecl(clang::DeclGroupRef(function_decl));
  return function_decl;
}

auto GetOrBuildCppUpcastFunction(Context& context, SemIR::LocId loc_id,
                                 SemIR::TypeId derived_type_id,
                                 SemIR::TypeId base_type_id) -> SemIR::InstId {
  auto key = std::pair(derived_type_id, base_type_id);
  if (auto cached = context.cpp_upcast_function_decls().Lookup(key)) {
    return cached.value();
  }
  auto* derived_decl = GetImportedCppRecordDecl(context, derived_type_id);
  auto* base_decl = GetImportedCppRecordDecl(context, base_type_id);
  CARBON_CHECK(derived_decl && base_decl && derived_decl->getDefinition());
  // `TryAppendCppBasePath` only appends a step that converts this way for an
  // accessible base that is not ambiguous, so Clang is not expected to reject
  // the body. If it does, its diagnostic stands alone and the failure is
  // cached.
  auto function_id = SemIR::ErrorInst::InstId;
  if (auto* function_decl = BuildCppUpcastFunctionDecl(
          context, GetCppLocation(context, loc_id),
          derived_decl->getDefinition(), base_decl)) {
    SemIR::ClangDeclSignature signature;
    signature.kind = SemIR::ClangDeclSignature::Normal;
    signature.num_params = 1;
    signature.passing_modes.assign(
        1, SemIR::ClangDeclSignature::PassingMode::ByValue);
    function_id = ImportCppFunctionDecl(
        context, loc_id, function_decl,
        context.clang_decl_signatures().Add(std::move(signature)));
  }
  context.cpp_upcast_function_decls().Insert(key, function_id);
  return function_id;
}

}  // namespace Carbon::Check
