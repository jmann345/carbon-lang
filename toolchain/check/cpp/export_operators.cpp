// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/export_operators.h"

#include <algorithm>
#include <optional>
#include <utility>

#include "clang/AST/ASTContext.h"
#include "clang/AST/DeclCXX.h"
#include "clang/AST/DeclTemplate.h"
#include "clang/AST/ExprCXX.h"
#include "clang/AST/TypeLoc.h"
#include "clang/Sema/Sema.h"
#include "common/set.h"
#include "llvm/ADT/STLExtras.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/context.h"
#include "toolchain/check/cpp/export.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/location.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/cpp/type_mapping.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_structure.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/impl.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// Returns the IR that defines `class_info`, which is `Local` if it is this IR,
// or `None` if the class has no owning declaration.
static auto GetClassDefiningIR(Context& context, const SemIR::Class& class_info)
    -> SemIR::ImportIRId {
  if (!class_info.first_owning_decl_id.has_value()) {
    return SemIR::ImportIRId::None;
  }
  return GetCanonicalImportIRInst(context, class_info.first_owning_decl_id)
      .ir_id();
}

// Returns the function that a complete impl has for the member of its interface
// at `index`, or `nullopt` if the member is not a function. A member that the
// impl takes from the interface's `default fn` is skipped too: a thunk cannot
// yet call it with its own specific.
static auto TryGetImplMemberFunction(Context& context, const SemIR::Impl& impl,
                                     SemIR::ElementIndex index)
    -> std::optional<SemIR::FunctionType> {
  // An imported impl's witness can be an error.
  LoadImportRef(context, impl.witness_id);
  auto witness = context.insts().TryGetAs<SemIR::ImplWitness>(
      context.constant_values().GetConstantInstId(impl.witness_id));
  if (!witness) {
    return std::nullopt;
  }
  LoadImportRef(context, witness->witness_table_id);
  auto table = context.insts().GetAs<SemIR::ImplWitnessTable>(
      context.constant_values().GetConstantInstId(witness->witness_table_id));
  auto entry_id = context.inst_blocks().Get(table.elements_id)[index.index];
  LoadImportRef(context, entry_id);
  auto fn_type = context.types().TryGetAs<SemIR::FunctionType>(
      context.insts()
          .Get(context.constant_values().GetConstantInstId(entry_id))
          .type_id());
  if (!fn_type) {
    return std::nullopt;
  }
  auto parent_scope_id =
      context.functions().Get(fn_type->function_id).parent_scope_id;
  const auto& interface = context.interfaces().Get(impl.interface.interface_id);
  if (parent_scope_id == interface.scope_with_self_id ||
      parent_scope_id == interface.scope_without_self_id) {
    return std::nullopt;
  }
  return fn_type;
}

// Returns the file that `class_info` of `file` comes from, and the class in it.
// An import can refer to any declaration of the class, so its declarations are
// not compared.
static auto GetCanonicalClass(const SemIR::File& file,
                              const SemIR::Class& class_info)
    -> std::pair<const SemIR::File*, SemIR::ClassId> {
  auto decl_id = class_info.latest_decl_id();
  if (!decl_id.has_value()) {
    return {&file, SemIR::ClassId::None};
  }
  auto [class_file, inst_id] = SemIR::GetCanonicalFileAndInstId(&file, decl_id);
  auto class_decl = class_file->insts().TryGetAs<SemIR::ClassDecl>(inst_id);
  return {class_file, class_decl ? class_decl->class_id : SemIR::ClassId::None};
}

// Returns whether an impl is for a `Core` interface that the C++ operator
// `op_kind` implements. If so, C++ can have its function as the operator.
static auto FindOperatorMember(const SemIR::File& file, const SemIR::Impl& impl,
                               clang::OverloadedOperatorKind op_kind)
    -> std::optional<CoreOperatorMember> {
  if (!impl.interface.interface_id.has_value()) {
    return std::nullopt;
  }
  const auto& interface = file.interfaces().Get(impl.interface.interface_id);
  if (!file.name_scopes().IsCorePackage(interface.parent_scope_id)) {
    return std::nullopt;
  }
  auto name = file.names().GetAsStringIfIdentifier(interface.name_id);
  // `-` is both unary `Core.Negate` and binary `Core.SubWith`; C++ overload
  // resolution picks between their exports by the number of operands.
  for (auto member : GetCoreOperatorMembers(op_kind)) {
    if (name == member.interface_name.name()) {
      return member;
    }
  }
  return std::nullopt;
}

// If C++ declares the entity that `decl_id` declares in `file`, returns the
// file that imported it from C++, and the declaration there.
static auto TryGetCppImport(const SemIR::File& file, SemIR::InstId decl_id)
    -> std::optional<std::pair<const SemIR::File*, SemIR::InstId>> {
  auto [cpp_file, cpp_decl_id] =
      SemIR::GetCanonicalFileAndInstId(&file, decl_id);
  auto source_id = cpp_file->insts().GetImportSource(cpp_decl_id);
  if (!source_id.has_value() ||
      cpp_file->import_ir_insts().Get(source_id).ir_id() !=
          SemIR::ImportIRId::Cpp) {
    return std::nullopt;
  }
  return std::pair(cpp_file, cpp_decl_id);
}

// Returns the class that an impl is for, if C++ can have its operators.
static auto GetSelfClassId(const SemIR::File& file, const SemIR::Impl& impl)
    -> SemIR::ClassId {
  // TODO: Export generic impls, and those for a specific of a generic class.
  if (impl.generic_id.has_value()) {
    return SemIR::ClassId::None;
  }
  auto self_type = file.constant_values().TryGetInstAs<SemIR::ClassType>(
      GetCanonicalFacet(file, file.constant_values().Get(impl.self_id)));
  if (!self_type || self_type->specific_id.has_value()) {
    return SemIR::ClassId::None;
  }
  const auto& class_info = file.classes().Get(self_type->class_id);
  // TODO: Export an impl for a C++ class or a number to the file of the other
  // operand's class, as in `1 + x`.
  if (class_info.generic_id.has_value() ||
      !class_info.first_owning_decl_id.has_value() ||
      TryGetCppImport(file, class_info.first_owning_decl_id)) {
    return SemIR::ClassId::None;
  }
  return self_type->class_id;
}

static auto GetFunctionPointerType(const SemIR::File& file,
                                   SemIR::ClangFunctionPointerTypeId type_id)
    -> clang::QualType {
  return clang::QualType(
      file.clang_function_pointer_types().Get(type_id).clang_type,
      /*Quals=*/0);
}

namespace {
// Looks for a type that C++ declares in another file, and that this file's C++
// code doesn't declare. Importing it from there is an error.
class MissingCppTypeFinder {
 public:
  explicit MissingCppTypeFinder(Context& context, const SemIR::File& file,
                                const SemIR::Impl& impl)
      : context_(&context), file_(&file), impl_(&impl) {}

  // Returns whether the import of the operator impl needs one.
  auto IsNeededForOperator() -> bool {
    VisitType(impl_->self_id);
    // The result type is an associated constant. The operator itself can have
    // other types than these, but it is only imported if something calls it.
    if (auto witness = TryGetConstant<SemIR::ImplWitness>(impl_->witness_id)) {
      auto table =
          TryGetConstant<SemIR::ImplWitnessTable>(witness->witness_table_id);
      for (auto entry_id : file_->inst_blocks().Get(table->elements_id)) {
        if (file_->types().Is<SemIR::FacetType>(
                file_->insts().Get(entry_id).type_id())) {
          VisitType(entry_id);
        }
      }
    }
    return IsMissing();
  }

  // Returns whether the import of the type of an operand needs one.
  auto IsNeededForOperand(SemIR::InstId type_inst_id) -> bool {
    VisitType(type_inst_id);
    return IsMissing();
  }

  // What is missing. This is empty for a class that has no name.
  auto missing_name() const -> llvm::StringRef { return *missing_name_; }

 private:
  // Returns the value of an instruction, if it is an `InstT`.
  template <typename InstT>
  auto TryGetConstant(SemIR::InstId inst_id) const -> std::optional<InstT> {
    if (!inst_id.has_value()) {
      return std::nullopt;
    }
    return file_->insts().TryGetAsIfValid<InstT>(
        file_->constant_values().GetConstantInstId(inst_id));
  }

  // Visits the classes that were found. The import of a class brings along its
  // definition, the types of its parameters, and an enclosing class.
  auto IsMissing() -> bool {
    while (!missing_name_ && !class_ids_.empty()) {
      const auto& class_info = file_->classes().Get(class_ids_.pop_back_val());
      auto witness = TryGetConstant<SemIR::CompleteTypeWitness>(
          class_info.complete_type_witness_id);
      auto adapt_decl = TryGetConstant<SemIR::AdaptDecl>(class_info.adapt_id);
      if ((class_info.is_complete() && !witness) ||
          (class_info.adapt_id.has_value() && !adapt_decl)) {
        // The class has an error in `file_`.
        missing_name_ = file_->names().GetFormatted(class_info.name_id);
      }
      if (witness) {
        VisitType(witness->object_repr_type_inst_id);
      }
      if (adapt_decl) {
        VisitType(adapt_decl->adapted_type_inst_id);
      }
      if (auto vtable_decl =
              TryGetConstant<SemIR::VtableDecl>(class_info.vtable_decl_id)) {
        for (auto entry_id :
             file_->inst_blocks().Get(file_->vtables()
                                          .Get(vtable_decl->vtable_id)
                                          .virtual_functions_id)) {
          if (auto fn_value = TryGetConstant<SemIR::StructValue>(entry_id)) {
            const auto& function = file_->functions().Get(
                file_->types()
                    .GetAs<SemIR::FunctionType>(fn_value->type_id)
                    .function_id);
            VisitTypesOf(function.call_param_patterns_id);
            VisitType(function.return_type_inst_id);
          }
        }
      }
      if (class_info.generic_id.has_value()) {
        VisitTypesOf(file_->generics().Get(class_info.generic_id).bindings_id);
      }
      if (class_info.parent_scope_id.has_value()) {
        VisitClassDecl(
            file_->name_scopes().Get(class_info.parent_scope_id).inst_id());
      }
    }
    return missing_name_.has_value();
  }

  auto VisitTypesOf(SemIR::InstBlockId block_id) -> void {
    for (auto inst_id : file_->inst_blocks().GetOrEmpty(block_id)) {
      VisitType(
          file_->types().GetTypeInstId(file_->insts().Get(inst_id).type_id()));
    }
  }

  auto VisitType(SemIR::InstId type_inst_id) -> void {
    if (!type_inst_id.has_value()) {
      return;
    }
    // What this doesn't look into, the import has to decide.
    VisitNamesInTypeStructure(
        *file_, file_->constant_values().GetConstantInstId(type_inst_id),
        impl_->interface,
        [&](const SemIR::EntityWithParamsBase* entity,
            SemIR::ClangFunctionPointerTypeId function_pointer_type_id) {
          if (entity) {
            VisitEntity(*entity);
            return;
          }
          auto type = GetFunctionPointerType(*file_, function_pointer_type_id);
          if (auto corresponding =
                  FindCorrespondingCppType(*context_, *file_, type);
              corresponding && corresponding->isNull()) {
            missing_name_ = type.getAsString();
          }
        });
  }

  auto VisitEntity(const SemIR::EntityWithParamsBase& entity) -> void {
    if (auto cpp_import = TryGetCppImport(*file_, entity.first_decl_id())) {
      auto [file, decl_id] = *cpp_import;
      const auto* clang_decl = file->clang_decls().Lookup(decl_id);
      if (!clang_decl || !HasCorrespondingClangDecl(
                             *context_, *file,
                             file->clang_decls().LookupId(clang_decl->key))) {
        missing_name_ = file_->names().GetFormatted(entity.name_id);
      }
      return;
    }
    VisitClassDecl(entity.first_decl_id());
  }

  auto VisitClassDecl(SemIR::InstId decl_id) -> void {
    if (auto class_decl = file_->insts().TryGetAs<SemIR::ClassDecl>(decl_id);
        class_decl &&
        seen_class_ids_.Insert(class_decl->class_id).is_inserted()) {
      class_ids_.push_back(class_decl->class_id);
    }
  }

  Context* context_;
  const SemIR::File* file_;
  const SemIR::Impl* impl_;
  std::optional<std::string> missing_name_;
  llvm::SmallVector<SemIR::ClassId> class_ids_;
  Set<SemIR::ClassId> seen_class_ids_;
};

// An impl in the file of its class with a type that this file's C++ code
// doesn't declare, and the name of the type.
struct ImplWithMissingType {
  SemIR::ImportIRId ir_id;
  SemIR::ImplId impl_id;
  std::string missing_name;
};
}  // namespace

// The interfaces of these operators have `ref self`, and the others `self`.
static auto IsRefSelfOperator(clang::OverloadedOperatorKind op_kind) -> bool {
  return clang::CXXOperatorCallExpr::isAssignmentOp(op_kind) ||
         op_kind == clang::OO_PlusPlus || op_kind == clang::OO_MinusMinus;
}

// Declares the operator `op_kind` with operands of exactly the types
// `operand_types` as a function that C++ can't call:
//
//   template <typename... Ts>
//     requires __is_same(void(X&, Operand&), void(Ts&...))
//   auto operator+(const Ts&...) -> void = delete;
//
// If `self` is a reference:
//
//   template <typename T0, typename... Ts>
//     requires __is_same(void(X&, Operand&), void(T0&, Ts&...))
//   auto operator+=(volatile T0&, const Ts&...) -> void = delete;
//
// This is in the namespace of the class `X`, where only argument-dependent
// lookup finds it. So it doesn't hide a member of a base class.
//
// C++ prefers each other function that is as good for these types. The pack
// makes other templates more specialized, whether their parameters are values
// or references. With a `T0&` for `self`, this function would still be better
// than one with a `const T&` or a `T&&` in this place.
static auto CreateDeletedOperator(Context& context, clang::SourceLocation loc,
                                  clang::OverloadedOperatorKind op_kind,
                                  llvm::ArrayRef<clang::QualType> operand_types,
                                  const std::string& message)
    -> clang::FunctionTemplateDecl* {
  auto* decl_context = operand_types.front()
                           ->getAsCXXRecordDecl()
                           ->getEnclosingNamespaceContext();
  auto& ast_context = context.ast_context();
  auto name = ast_context.DeclarationNames.getCXXOperatorName(op_kind);

  llvm::SmallVector<clang::NamedDecl*> template_params;
  auto add_template_param = [&](llvm::StringRef name, bool is_pack) {
    template_params.push_back(clang::TemplateTypeParmDecl::Create(
        ast_context, decl_context, loc, loc, /*D=*/0,
        /*P=*/template_params.size(), &ast_context.Idents.get(name),
        /*Typename=*/true, is_pack));
    return ast_context.getTypeDeclType(
        cast<clang::TypeDecl>(template_params.back()));
  };
  llvm::SmallVector<clang::QualType> param_types;
  llvm::SmallVector<clang::QualType> deduced_types;
  if (IsRefSelfOperator(op_kind)) {
    auto type = add_template_param("T0", /*is_pack=*/false);
    param_types.push_back(
        ast_context.getLValueReferenceType(ast_context.getVolatileType(type)));
    deduced_types.push_back(ast_context.getLValueReferenceType(type));
  }
  auto pack_type = add_template_param("Ts", /*is_pack=*/true);
  param_types.push_back(ast_context.getPackExpansionType(
      ast_context.getLValueReferenceType(ast_context.getConstType(pack_type)),
      /*NumExpansions=*/std::nullopt));
  deduced_types.push_back(ast_context.getPackExpansionType(
      ast_context.getLValueReferenceType(pack_type),
      /*NumExpansions=*/std::nullopt));

  // The types are references here, because a function type changes others.
  auto get_type_list = [&](llvm::ArrayRef<clang::QualType> types) {
    return ast_context.getTrivialTypeSourceInfo(
        ast_context.getFunctionType(ast_context.VoidTy, types,
                                    clang::FunctionProtoType::ExtProtoInfo()),
        loc);
  };
  llvm::SmallVector<clang::QualType> impl_types;
  for (auto operand_type : operand_types) {
    impl_types.push_back(ast_context.getLValueReferenceType(operand_type));
  }
  auto* condition = clang::TypeTraitExpr::Create(
      ast_context, ast_context.BoolTy, loc, clang::TypeTrait::BTT_IsSame,
      {get_type_list(impl_types), get_type_list(deduced_types)}, loc,
      /*Value=*/false);

  auto type =
      ast_context.getFunctionType(ast_context.VoidTy, param_types,
                                  clang::FunctionProtoType::ExtProtoInfo());
  auto* type_info = ast_context.getTrivialTypeSourceInfo(type, loc);
  auto* function_decl = clang::FunctionDecl::Create(
      ast_context, decl_context, loc, loc, name, type, type_info,
      clang::SC_None, /*UsesFPIntrin=*/false, /*isInlineSpecified=*/true);
  llvm::SmallVector<clang::ParmVarDecl*> params;
  auto type_loc = type_info->getTypeLoc().castAs<clang::FunctionProtoTypeLoc>();
  for (auto [i, param_type] : llvm::enumerate(param_types)) {
    params.push_back(clang::ParmVarDecl::Create(
        ast_context, function_decl, loc, loc, /*Id=*/nullptr, param_type,
        ast_context.getTrivialTypeSourceInfo(param_type, loc), clang::SC_None,
        /*DefArg=*/nullptr));
    params.back()->setScopeInfo(/*scopeDepth=*/0, /*parameterIndex=*/i);
    // An instantiation takes the parameters from here.
    type_loc.setParam(i, params.back());
  }
  function_decl->setParams(params);
  function_decl->setDeletedAsWritten(
      true, ast_context.getPredefinedStringLiteralFromCache(message));

  auto* template_decl = clang::FunctionTemplateDecl::Create(
      ast_context, decl_context, loc, name,
      clang::TemplateParameterList::Create(ast_context, loc, loc,
                                           template_params, loc, condition),
      function_decl);
  function_decl->setDescribedFunctionTemplate(template_decl);
  decl_context->addDecl(template_decl);
  return template_decl;
}

// Returns the C++ types of the operands of an impl, or nothing if C++ doesn't
// have one of them.
static auto MapExactOperandTypesToCpp(Context& context,
                                      llvm::ArrayRef<SemIR::TypeId> type_ids)
    -> llvm::SmallVector<clang::QualType> {
  llvm::SmallVector<clang::QualType> operand_types;
  for (auto type_id : type_ids) {
    auto type = MapToCppType(context, type_id, /*diagnose=*/false);
    if (type.isNull()) {
      return {};
    }
    operand_types.push_back(
        context.ast_context().getUnqualifiedArrayType(type));
  }
  return operand_types;
}

// Gives C++ a deleted function for the operator `op_kind` of the impl `impl_id`
// for an exported class, which C++ can't call. Does nothing if C++ doesn't have
// the type of an operand.
static auto ExportUncallableOperator(Context& context, SemIR::ImplId impl_id,
                                     clang::OverloadedOperatorKind op_kind)
    -> void {
  auto& state = context.cpp_context()->exported_operators();
  // TODO: `[]` has to be a member, which would hide those of a base class.
  if (op_kind == clang::OO_Subscript ||
      state.templates.Contains(std::pair(impl_id, op_kind))) {
    return;
  }
  const auto& impl = context.impls().Get(impl_id);
  llvm::SmallVector<SemIR::TypeId> type_ids = {
      context.types().GetTypeIdForTypeInstId(impl.self_id)};
  for (auto arg_id : context.inst_blocks().Get(
           context.specifics().GetArgsOrEmpty(impl.interface.specific_id))) {
    type_ids.push_back(context.types().GetTypeIdForTypeInstId(arg_id));
  }
  auto operand_types = MapExactOperandTypesToCpp(context, type_ids);
  if (operand_types.empty()) {
    return;
  }

  // Without its `!=`, C++ would also use a `==` with the operands exchanged.
  llvm::SmallVector<clang::OverloadedOperatorKind> op_kinds = {op_kind};
  if (op_kind == clang::OO_EqualEqual) {
    op_kinds.push_back(clang::OO_ExclaimEqual);
  }
  auto loc = GetCppLocation(context, SemIR::LocId(impl.latest_decl_id()));
  for (auto kind : op_kinds) {
    auto& template_decl =
        state.templates.Insert(std::pair(impl_id, kind), nullptr).value();
    if (template_decl) {
      continue;
    }
    template_decl =
        CreateDeletedOperator(context, loc, kind, operand_types,
                              "C++ can't call this operator of a Carbon impl");
    state.impls_of_templates.Insert(template_decl, impl_id);
  }
}

// Returns the canonical type of the C++ parameter for an operand, without
// `const`, or a null type if there is no C++ type.
static auto MapOperandTypeToCpp(Context& context, SemIR::TypeId type_id)
    -> clang::QualType {
  auto& ast_context = context.ast_context();
  auto cpp_type = MapToCppType(context, type_id, /*diagnose=*/false);
  if (!cpp_type.isNull() &&
      (cpp_type->isRecordType() || cpp_type->isArrayType())) {
    cpp_type =
        ast_context.getLValueReferenceType(ast_context.getConstType(cpp_type));
  }
  return cpp_type.isNull() ? cpp_type
                           : cpp_type.getCanonicalType().getUnqualifiedType();
}

// Creates `struct undeclared_type { undeclared_type(...); };` and
// `enum class undeclared_enum : int {};`. No name lookup finds these.
static auto CreatePlaceholders(Context& context) -> void {
  auto& ast_context = context.ast_context();
  clang::SourceLocation loc;
  auto* record_decl = clang::CXXRecordDecl::Create(
      ast_context, clang::TagTypeKind::Struct,
      ast_context.getTranslationUnitDecl(), loc, loc,
      &ast_context.Idents.get("undeclared_type"));
  record_decl->startDefinition();
  clang::FunctionProtoType::ExtProtoInfo ext_proto_info;
  ext_proto_info.Variadic = true;
  auto type =
      ast_context.getFunctionType(ast_context.VoidTy, {}, ext_proto_info);
  auto name = ast_context.DeclarationNames.getCXXConstructorName(
      ast_context.getCanonicalTagType(record_decl));
  auto* constructor_decl = clang::CXXConstructorDecl::Create(
      ast_context, record_decl, loc, {name, loc}, type,
      ast_context.getTrivialTypeSourceInfo(type, loc),
      clang::ExplicitSpecifier(), /*UsesFPIntrin=*/false, /*isInline=*/true,
      /*isImplicitlyDeclared=*/false, clang::ConstexprSpecKind::Unspecified);
  constructor_decl->setAccess(clang::AS_public);
  record_decl->addDecl(constructor_decl);
  record_decl->completeDefinition();

  auto* enum_decl = clang::EnumDecl::Create(
      ast_context, ast_context.getTranslationUnitDecl(), loc, loc,
      &ast_context.Idents.get("undeclared_enum"), /*PrevDecl=*/nullptr,
      /*IsScoped=*/true, /*IsScopedUsingClassTag=*/true, /*IsFixed=*/true);
  enum_decl->setIntegerType(ast_context.IntTy);
  enum_decl->startDefinition();
  enum_decl->completeDefinition(ast_context.IntTy, ast_context.IntTy,
                                /*NumPositiveBits=*/0, /*NumNegativeBits=*/0);

  auto& state = context.cpp_context()->exported_operators();
  state.placeholder_class = record_decl;
  state.placeholder_enum = enum_decl;
}

// Returns the type that a deleted operator has for an operand type of `file`
// that this file's C++ code can't have. Only what can have any type converts to
// it: a list in braces, or for a pointer a null pointer constant.
static auto MapMissingOperandTypeToCpp(Context& context,
                                       const SemIR::File& file,
                                       SemIR::InstId type_inst_id)
    -> clang::QualType {
  auto& ast_context = context.ast_context();
  auto& state = context.cpp_context()->exported_operators();
  if (!state.placeholder_class) {
    CreatePlaceholders(context);
  }
  clang::QualType type =
      ast_context.getCanonicalTagType(state.placeholder_class);

  auto get_value = [&](SemIR::InstId inst_id) {
    return file.insts().Get(file.constant_values().GetConstantInstId(inst_id));
  };
  auto inst = get_value(type_inst_id);
  if (auto const_type = inst.TryAs<SemIR::ConstType>()) {
    inst = get_value(const_type->inner_id);
  }
  bool is_pointer = inst.Is<SemIR::PointerType>();
  if (auto fn_type = inst.TryAs<SemIR::CppFunctionPointerType>()) {
    is_pointer = true;
    if (auto cpp_type = FindCorrespondingCppType(
            context, file, GetFunctionPointerType(file, fn_type->clang_type_id),
            state.placeholder_class);
        cpp_type && !cpp_type->isNull()) {
      return cpp_type->getCanonicalType();
    }
  } else if (auto class_type = inst.TryAs<SemIR::ClassType>()) {
    is_pointer = SemIR::RecognizedTypeInfo::ForType(file, *class_type).kind ==
                 SemIR::RecognizedTypeInfo::Optional;
    const auto* clang_decl = file.clang_decls().Lookup(
        file.classes().Get(class_type->class_id).first_decl_id());
    if (clang_decl && isa<clang::EnumDecl>(clang_decl->decl())) {
      return ast_context.getCanonicalTagType(state.placeholder_enum);
    }
  }
  if (is_pointer) {
    return ast_context.getPointerType(type);
  }
  return ast_context.getLValueReferenceType(ast_context.getConstantArrayType(
      type.withConst(), llvm::APInt(64, 64), /*SizeExpr=*/nullptr,
      clang::ArraySizeModifier::Normal, /*IndexTypeQuals=*/0));
}

// Returns the operands that C++ has for an operator impl of another file, or
// `nullopt` if one has no C++ type.
static auto MapMissingOperandsToCpp(Context& context,
                                    const ImplWithMissingType& missing)
    -> std::optional<ExportedOperatorOperands> {
  const auto& file = *context.import_irs().Get(missing.ir_id).sem_ir;
  const auto& impl = file.impls().Get(missing.impl_id);
  ExportedOperatorOperands operands = {.cpp_types = {}, .has_const = false};
  for (auto arg_id : file.inst_blocks().Get(
           file.specifics().GetArgsOrEmpty(impl.interface.specific_id))) {
    auto const_id = file.constant_values().Get(arg_id);
    auto cpp_type =
        MissingCppTypeFinder(context, file, impl).IsNeededForOperand(arg_id)
            ? MapMissingOperandTypeToCpp(context, file, arg_id)
            : MapOperandTypeToCpp(
                  context, context.types().GetTypeIdForTypeConstantId(
                               ImportId(context, missing.ir_id, const_id)));
    if (cpp_type.isNull()) {
      return std::nullopt;
    }
    operands.cpp_types.push_back(cpp_type);
    operands.has_const |=
        file.constant_values().InstIs<SemIR::ConstType>(const_id);
  }
  return operands;
}

// Returns the location of an impl with a missing type.
static auto GetMissingImplLocation(Context& context,
                                   const ImplWithMissingType& missing)
    -> clang::SourceLocation {
  const auto& file = *context.import_irs().Get(missing.ir_id).sem_ir;
  return GetCppLocation(
      context,
      SemIR::LocId(context.import_ir_insts().Add(SemIR::ImportIRInst(
          missing.ir_id, file.impls().Get(missing.impl_id).latest_decl_id()))));
}

// Returns why C++ can't call the operator of an impl with a missing type.
static auto GetDeletedMessage(const ImplWithMissingType& missing)
    -> std::string {
  std::string message = "C++ can't call this operator of a Carbon impl";
  if (!missing.missing_name.empty()) {
    message +=
        ", because this file doesn't declare `" + missing.missing_name + "`";
  }
  return message;
}

// Returns the operator `op` of an impl with a missing type as a member that C++
// can't call. It has the same operands as in a file that declares the type. So
// C++ finds the same operators in both files, and it is an error to use this
// one here.
static auto GetDeletedMember(Context& context,
                             const ImplWithMissingType& missing,
                             const ExportedOperator& op,
                             const ExportedOperatorOperands& operands)
    -> clang::FunctionDecl* {
  // The type of the parameter changes when this file declares a missing type.
  const auto& param_types = operands.cpp_types;
  ExportedOperators::MemberKey key(
      missing.ir_id, missing.impl_id, op.kind,
      param_types.empty() ? nullptr : param_types.front().getTypePtr());
  auto& state = context.cpp_context()->exported_operators();
  auto& method_decl = state.deleted_members.Insert(key, nullptr).value();
  if (method_decl) {
    return method_decl;
  }

  auto& ast_context = context.ast_context();
  auto loc = GetMissingImplLocation(context, missing);
  clang::FunctionProtoType::ExtProtoInfo ext_proto_info;
  if (IsRefSelfOperator(op.kind)) {
    ext_proto_info.RefQualifier = clang::RQ_LValue;
  } else {
    ext_proto_info.TypeQuals.addConst();
  }
  auto type = ast_context.getFunctionType(ast_context.VoidTy, param_types,
                                          ext_proto_info);
  method_decl = clang::CXXMethodDecl::Create(
      ast_context, op.record_decl, loc,
      {ast_context.DeclarationNames.getCXXOperatorName(op.kind), loc}, type,
      ast_context.getTrivialTypeSourceInfo(type, loc), clang::SC_None,
      /*UsesFPIntrin=*/false, /*isInline=*/true,
      clang::ConstexprSpecKind::Unspecified, loc);
  llvm::SmallVector<clang::ParmVarDecl*> params;
  for (auto param_type : param_types) {
    params.push_back(clang::ParmVarDecl::Create(
        ast_context, method_decl, loc, loc, /*Id=*/nullptr, param_type,
        /*TInfo=*/nullptr, clang::SC_None, /*DefArg=*/nullptr));
  }
  method_decl->setParams(params);
  method_decl->setAccess(clang::AS_public);
  method_decl->setDeletedAsWritten(
      true, ast_context.getPredefinedStringLiteralFromCache(
                GetDeletedMessage(missing)));
  op.record_decl->addHiddenDecl(method_decl);
  return method_decl;
}

namespace {
// The operator of an impl, as C++ can have it.
struct Candidate {
  // This is `None` for an impl that is not imported.
  SemIR::ImplId impl_id;
  SemIR::LocId loc_id;
  // This has no function if `missing` is given.
  ExportedOperator op;
  ExportedOperatorOperands operands;
  const ImplWithMissingType* missing = nullptr;
};

// Finds the operators `op_kind` that C++ has.
class OperatorFinder {
 public:
  explicit OperatorFinder(Context& context,
                          clang::OverloadedOperatorKind op_kind)
      : context_(&context), op_kind_(op_kind) {}

  // Returns the operators that are members of an exported class: those of the
  // impls in this file and in the file of the class. So the result does not
  // depend on which other impls happen to be imported.
  auto FindMembers(SemIR::ClassId class_id, clang::CXXRecordDecl* record_decl)
      -> llvm::SmallVector<Candidate>;

  // Returns the operator of an impl that this file knows, or `nullopt` if C++
  // doesn't see it.
  auto MakeCandidate(SemIR::ImplId impl_id, clang::CXXRecordDecl* record_decl)
      -> std::optional<Candidate>;

  // Returns the impls that C++ didn't see, but can see without a new impl.
  auto unseen_impl_ids() const -> llvm::ArrayRef<SemIR::ImplId> {
    return unseen_impl_ids_;
  }

  // Returns whether there are impls with a type that this file's C++ code
  // doesn't declare.
  auto has_missing() const -> bool { return !missing_.empty(); }

 private:
  // Imports the impls for a class that the file of the class has. They are
  // found then however the class reached this file. Those that have a type
  // which this file's C++ code doesn't declare are not imported, but go to
  // `missing_`.
  auto ImportImpls(SemIR::ClassId class_id) -> void;

  // Returns the operators of the impls in `missing_`.
  auto MakeMissingCandidates(clang::CXXRecordDecl* record_decl)
      -> llvm::SmallVector<Candidate>;

  Context* context_;
  clang::OverloadedOperatorKind op_kind_;
  llvm::SmallVector<SemIR::ImplId> unseen_impl_ids_;
  llvm::SmallVector<ImplWithMissingType> missing_;
};
}  // namespace

auto OperatorFinder::ImportImpls(SemIR::ClassId class_id) -> void {
  const auto& class_info = context_->classes().Get(class_id);
  auto ir_id = GetClassDefiningIR(*context_, class_info);
  if (!ir_id.has_value() || ir_id == SemIR::ImportIRId::Local ||
      ir_id == SemIR::ImportIRId::Cpp) {
    return;
  }
  const auto& file = *context_->import_irs().Get(ir_id).sem_ir;
  auto canonical_class = GetCanonicalClass(context_->sem_ir(), class_info);
  for (auto [impl_id, impl] : file.impls().enumerate()) {
    if (!FindOperatorMember(file, impl, op_kind_)) {
      continue;
    }
    auto self_class_id = GetSelfClassId(file, impl);
    if (!self_class_id.has_value() ||
        GetCanonicalClass(file, file.classes().Get(self_class_id)) !=
            canonical_class) {
      continue;
    }
    MissingCppTypeFinder finder(*context_, file, impl);
    if (finder.IsNeededForOperator()) {
      missing_.push_back({.ir_id = ir_id,
                          .impl_id = impl_id,
                          .missing_name = finder.missing_name().str()});
    } else {
      ImportId(*context_, ir_id, impl_id);
    }
  }
}

auto OperatorFinder::MakeMissingCandidates(clang::CXXRecordDecl* record_decl)
    -> llvm::SmallVector<Candidate> {
  llvm::SmallVector<Candidate> candidates;
  for (const auto& item : missing_) {
    if (auto operands = MapMissingOperandsToCpp(*context_, item)) {
      candidates.push_back(
          {.impl_id = SemIR::ImplId::None,
           .loc_id = SemIR::LocId::None,
           .op = {.kind = op_kind_, .record_decl = record_decl},
           .operands = std::move(*operands),
           .missing = &item});
    }
  }
  return candidates;
}

auto OperatorFinder::FindMembers(SemIR::ClassId class_id,
                                 clang::CXXRecordDecl* record_decl)
    -> llvm::SmallVector<Candidate> {
  ImportImpls(class_id);
  auto class_ir =
      GetClassDefiningIR(*context_, context_->classes().Get(class_id));

  llvm::SmallVector<SemIR::ImplId> impl_ids;
  for (auto [impl_id, impl] : context_->impls().enumerate()) {
    auto impl_ir =
        GetCanonicalImportIRInst(*context_, impl.latest_decl_id()).ir_id();
    if ((impl_ir == SemIR::ImportIRId::Local || impl_ir == class_ir) &&
        impl.witness_id != SemIR::ErrorInst::InstId &&
        FindOperatorMember(context_->sem_ir(), impl, op_kind_) &&
        GetSelfClassId(context_->sem_ir(), impl) == class_id) {
      impl_ids.push_back(impl_id);
    }
  }

  auto candidates = MakeMissingCandidates(record_decl);
  for (auto impl_id : impl_ids) {
    if (auto candidate = MakeCandidate(impl_id, record_decl)) {
      candidates.push_back(std::move(*candidate));
    }
  }
  return candidates;
}

auto OperatorFinder::MakeCandidate(SemIR::ImplId impl_id,
                                   clang::CXXRecordDecl* record_decl)
    -> std::optional<Candidate> {
  const auto& impl = context_->impls().Get(impl_id);
  if (!impl.is_complete()) {
    unseen_impl_ids_.push_back(impl_id);
    ExportUncallableOperator(*context_, impl_id, op_kind_);
    return std::nullopt;
  }
  const auto& interface =
      context_->interfaces().Get(impl.interface.interface_id);
  auto member = FindOperatorMember(context_->sem_ir(), impl, op_kind_);
  CARBON_CHECK(member);
  auto op_name_id = context_->core_identifiers().AddNameId(member->op_name);

  // Find the member in the impl's witness table. An imported impl's scope has
  // no members, so name lookup cannot find it there.
  SemIR::LocId loc_id(impl.definition_id.has_value() ? impl.definition_id
                                                     : impl.latest_decl_id());
  auto op_lookup = LookupNameInExactScope(
      *context_, loc_id, op_name_id, interface.scope_with_self_id,
      context_->name_scopes().Get(interface.scope_with_self_id));
  auto assoc_entity = op_lookup.is_found()
                          ? context_->insts().TryGetAs<SemIR::AssociatedEntity>(
                                context_->constant_values().GetConstantInstId(
                                    op_lookup.target_inst_id()))
                          : std::nullopt;
  if (!assoc_entity) {
    return std::nullopt;
  }
  auto fn_type = TryGetImplMemberFunction(*context_, impl, assoc_entity->index);
  if (!fn_type) {
    ExportUncallableOperator(*context_, impl_id, op_kind_);
    return std::nullopt;
  }

  if (!context_->functions()
           .Get(fn_type->function_id)
           .self_param_id.has_value()) {
    return std::nullopt;
  }

  ExportedOperator op = {.kind = op_kind_,
                         .fn_type = *fn_type,
                         .member_name_id = op_name_id,
                         .impl_scope_id = impl.scope_id,
                         .record_decl = record_decl};
  // C++ can't call an operator if an operand or the result has no C++ type.
  auto operands = MapOperatorOperandsToCpp(*context_, loc_id, op);
  if (!operands) {
    unseen_impl_ids_.push_back(impl_id);
    ExportUncallableOperator(*context_, impl_id, op_kind_);
    return std::nullopt;
  }
  return Candidate{.impl_id = impl_id,
                   .loc_id = loc_id,
                   .op = op,
                   .operands = std::move(*operands)};
}

// C++ can't have two members with the same signature. Returns the one of these
// that it has: the one with no `const` operand. If there is not exactly one, it
// keeps what it has, which can be none.
static auto ChooseOperator(
    llvm::ArrayRef<const Candidate*> same,
    llvm::function_ref<auto(const Candidate*)->bool> is_exported)
    -> const Candidate* {
  if (same.size() == 1) {
    return same.front();
  }
  const Candidate* kept = nullptr;
  llvm::SmallVector<const Candidate*> non_const;
  for (const auto* candidate : same) {
    if (!candidate->operands.has_const) {
      non_const.push_back(candidate);
    }
    if (is_exported(candidate) && (!kept || kept->operands.has_const)) {
      kept = candidate;
    }
  }
  return non_const.size() == 1 ? non_const.front() : kept;
}

// Returns the C++ function of an operator, which is null if there was an error.
static auto GetOrExportOperator(Context& context, const Candidate& candidate,
                                bool is_replacement) -> clang::FunctionDecl* {
  if (candidate.missing) {
    return GetDeletedMember(context, *candidate.missing, candidate.op,
                            candidate.operands);
  }
  auto& state = context.cpp_context()->exported_operators();
  std::pair key(candidate.impl_id, candidate.op.kind);
  if (auto lookup = state.functions.Lookup(key)) {
    return lookup.value();
  }
  auto op = candidate.op;
  op.is_replacement = is_replacement;
  auto* function_decl =
      ExportOperatorFunctionToCpp(context, candidate.loc_id, op);
  state.functions.Insert(key, function_decl);
  if (function_decl) {
    state.undefined.push_back(
        {.loc_id = candidate.loc_id, .op = op, .function_decl = function_decl});
  }
  return function_decl;
}

auto ExportOperatorsToCpp(Context& context, clang::CXXRecordDecl* record_decl,
                          clang::OverloadedOperatorKind op_kind)
    -> std::optional<llvm::SmallVector<clang::NamedDecl*>> {
  auto& state = context.cpp_context()->exported_operators();
  std::pair<const clang::CXXRecordDecl*, clang::OverloadedOperatorKind>
      question(record_decl, op_kind);

  int num_impls = static_cast<int>(context.impls().size());
  if (auto last = state.answers.Lookup(question);
      last && last.value().num_impls == num_impls) {
    auto unseen_impl_ids = last.value().unseen_impl_ids;
    OperatorFinder finder(context, op_kind);
    if (llvm::none_of(unseen_impl_ids, [&](SemIR::ImplId impl_id) {
          return finder.MakeCandidate(impl_id, record_decl);
        })) {
      return std::nullopt;
    }
  }

  llvm::SmallVector<clang::NamedDecl*> exported;
  auto owned = SemIR::GetAsCarbonOwnedClass(context.sem_ir(), record_decl);
  if (!owned || owned->second.specific_id.has_value() ||
      context.classes().Get(owned->second.class_id).generic_id.has_value()) {
    // Only concrete non-generic classes are supported here.
    return exported;
  }
  OperatorFinder finder(context, op_kind);
  auto candidates = finder.FindMembers(owned->second.class_id, record_decl);

  auto is_exported = [&](const Candidate* candidate) {
    return state.functions.Contains(std::pair(candidate->impl_id, op_kind));
  };
  for (const auto& candidate : candidates) {
    llvm::SmallVector<const Candidate*> same;
    for (const auto& other : candidates) {
      if (other.operands.cpp_types == candidate.operands.cpp_types) {
        same.push_back(&other);
      }
    }
    const auto* chosen = ChooseOperator(same, is_exported);
    if (!chosen && same.front() == &candidate) {
      // C++ can't tell which of these Carbon would call.
      if (candidate.missing) {
        chosen = &candidate;
      } else {
        ExportUncallableOperator(context, candidate.impl_id, op_kind);
      }
    }
    if (chosen != &candidate) {
      continue;
    }
    if (auto* function_decl = GetOrExportOperator(
            context, candidate, llvm::any_of(same, is_exported))) {
      exported.push_back(function_decl);
    }
  }
  state.answers.Update(
      question,
      // The C++ code can declare a missing type before the next time.
      {.num_impls =
           finder.has_missing() ? -1 : static_cast<int>(context.impls().size()),
       .unseen_impl_ids = llvm::to_vector(finder.unseen_impl_ids())});
  return exported;
}

auto GetImplOfDeletedOperator(Context& context,
                              const clang::FunctionDecl* function_decl)
    -> SemIR::ImplId {
  auto* template_decl =
      function_decl ? function_decl->getPrimaryTemplate() : nullptr;
  if (function_decl && !template_decl) {
    template_decl = function_decl->getDescribedFunctionTemplate();
  }
  auto lookup =
      context.cpp_context()->exported_operators().impls_of_templates.Lookup(
          template_decl);
  return lookup ? lookup.value() : SemIR::ImplId::None;
}

auto DefineUsedOperators(Context& context) -> bool {
  auto& undefined = context.cpp_context()->exported_operators().undefined;
  auto* used_begin =
      std::stable_partition(undefined.begin(), undefined.end(),
                            [](const ExportedOperators::Undefined& item) {
                              return !item.function_decl->isUsed();
                            });
  llvm::SmallVector<ExportedOperators::Undefined> used(used_begin,
                                                       undefined.end());
  undefined.erase(used_begin, undefined.end());
  for (const auto& item : used) {
    DefineExportedOperatorFunction(context, item.loc_id, item.op,
                                   item.function_decl);
  }
  return !used.empty();
}

}  // namespace Carbon::Check
