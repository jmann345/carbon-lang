// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/export_operators.h"

#include <algorithm>
#include <optional>
#include <utility>

#include "clang/AST/ASTContext.h"
#include "clang/AST/DeclCXX.h"
#include "clang/AST/ExprCXX.h"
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

  // What is missing.
  auto missing_name() const -> llvm::StringRef { return missing_name_; }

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
    while (missing_name_.empty() && !class_ids_.empty()) {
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
    return !missing_name_.empty();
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
  std::string missing_name_;
  llvm::SmallVector<SemIR::ClassId> class_ids_;
  Set<SemIR::ClassId> seen_class_ids_;
};
}  // namespace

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

// Returns the operands that the interface of an operator impl in `file` names,
// or `nullopt` if one has no C++ type. The signature of the operator, which C++
// needs to call it, can have other types that C++ doesn't have.
static auto MapInterfaceOperandsToCpp(Context& context, SemIR::ImportIRId ir_id,
                                      const SemIR::File& file,
                                      const SemIR::Impl& impl)
    -> std::optional<ExportedOperatorOperands> {
  ExportedOperatorOperands operands = {.cpp_types = {}, .has_const = false};
  auto specific_id = impl.interface.specific_id;
  if (!specific_id.has_value()) {
    return operands;
  }
  for (auto arg_id :
       file.inst_blocks().Get(file.specifics().Get(specific_id).args_id)) {
    auto const_id = file.constant_values().Get(arg_id);
    clang::QualType cpp_type;
    if (ir_id != SemIR::ImportIRId::Local &&
        MissingCppTypeFinder(context, file, impl).IsNeededForOperand(arg_id)) {
      cpp_type = MapMissingOperandTypeToCpp(context, file, arg_id);
    } else {
      cpp_type = MapOperandTypeToCpp(
          context, context.types().GetTypeIdForTypeConstantId(
                       ir_id == SemIR::ImportIRId::Local
                           ? const_id
                           : ImportId(context, ir_id, const_id)));
    }
    if (cpp_type.isNull()) {
      return std::nullopt;
    }
    operands.cpp_types.push_back(cpp_type);
    operands.has_const |=
        file.constant_values().InstIs<SemIR::ConstType>(const_id);
  }
  return operands;
}

// Returns a new member operator of `record_decl` that C++ can't call, because
// this file's C++ code doesn't declare `missing_name` if that is not empty.
static auto CreateDeletedOperator(Context& context, SemIR::LocId loc_id,
                                  clang::CXXRecordDecl* record_decl,
                                  clang::OverloadedOperatorKind op_kind,
                                  llvm::ArrayRef<clang::QualType> param_types,
                                  llvm::StringRef missing_name)
    -> clang::FunctionDecl* {
  auto& ast_context = context.ast_context();
  auto clang_loc = GetCppLocation(context, loc_id);

  // The interfaces of these operators have `ref self`, and the others `self`.
  clang::FunctionProtoType::ExtProtoInfo ext_proto_info;
  if (clang::CXXOperatorCallExpr::isAssignmentOp(op_kind) ||
      op_kind == clang::OO_PlusPlus || op_kind == clang::OO_MinusMinus) {
    ext_proto_info.RefQualifier = clang::RQ_LValue;
  } else {
    ext_proto_info.TypeQuals.addConst();
  }
  auto type = ast_context.getFunctionType(ast_context.VoidTy, param_types,
                                          ext_proto_info);
  auto* method_decl = clang::CXXMethodDecl::Create(
      ast_context, record_decl, clang_loc,
      {ast_context.DeclarationNames.getCXXOperatorName(op_kind), clang_loc},
      type, ast_context.getTrivialTypeSourceInfo(type, clang_loc),
      clang::SC_None, /*UsesFPIntrin=*/false, /*isInline=*/true,
      clang::ConstexprSpecKind::Unspecified, clang_loc);
  llvm::SmallVector<clang::ParmVarDecl*> params;
  for (auto param_type : param_types) {
    params.push_back(clang::ParmVarDecl::Create(
        ast_context, method_decl, clang_loc, clang_loc, /*Id=*/nullptr,
        param_type, /*TInfo=*/nullptr, clang::SC_None, /*DefArg=*/nullptr));
  }
  method_decl->setParams(params);
  method_decl->setAccess(clang::AS_public);
  std::string message = "C++ can't call this operator of a Carbon impl";
  if (!missing_name.empty()) {
    message +=
        (", because this file doesn't declare `" + missing_name + "`").str();
  }
  method_decl->setDeletedAsWritten(
      true, ast_context.getPredefinedStringLiteralFromCache(message));
  record_decl->addHiddenDecl(method_decl);
  return method_decl;
}

namespace {
// The operator of an impl, as C++ can have it.
struct Candidate {
  ExportedOperators::ImplInFile impl;
  SemIR::ClassId self_class_id;
  SemIR::LocId loc_id;
  ExportedOperator op;
  ExportedOperatorOperands operands;
  // What this file's C++ code has to declare before it can call this.
  std::string missing_name = "";

  auto is_callable() const -> bool {
    return op.fn_type.function_id.has_value();
  }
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

  // Returns whether one of the operators that C++ couldn't call when it last
  // asked is different now.
  auto HasChanged(llvm::ArrayRef<ExportedOperators::Uncallable> last,
                  clang::CXXRecordDecl* record_decl) -> bool;

  // Returns the operators that C++ can't call, but can call without a new impl.
  auto uncallable() && -> llvm::SmallVector<ExportedOperators::Uncallable> {
    return std::move(uncallable_);
  }

 private:
  struct FoundImpl {
    ExportedOperators::ImplInFile impl;
    SemIR::ClassId self_class_id;
  };

  // Imports the impls for a class that the file of the class has. They are
  // found then however the class reached this file. Returns those that have a
  // type which this file's C++ code doesn't declare. They are not imported.
  auto ImportImpls(SemIR::ClassId class_id) -> llvm::SmallVector<FoundImpl>;

  // Returns the impls that this file knows.
  auto FindImpls() -> llvm::SmallVector<FoundImpl>;

  // Returns the operator that an impl has, or `nullopt` if C++ doesn't see it.
  auto MakeCandidate(const FoundImpl& found, clang::CXXRecordDecl* record_decl)
      -> std::optional<Candidate>;

  // The same for one that C++ can't call.
  auto MakeUncallableCandidate(const FoundImpl& found,
                               clang::CXXRecordDecl* record_decl,
                               const SemIR::File& file, SemIR::LocId loc_id)
      -> std::optional<Candidate>;

  Context* context_;
  clang::OverloadedOperatorKind op_kind_;
  llvm::SmallVector<ExportedOperators::Uncallable> uncallable_;
};
}  // namespace

auto OperatorFinder::ImportImpls(SemIR::ClassId class_id)
    -> llvm::SmallVector<FoundImpl> {
  llvm::SmallVector<FoundImpl> not_imported;
  auto ir_id = GetClassDefiningIR(*context_, context_->classes().Get(class_id));
  // The impls of the API file of this file are always imported.
  if (!ir_id.has_value() || ir_id == SemIR::ImportIRId::Local ||
      ir_id == SemIR::ImportIRId::ApiForImpl ||
      ir_id == SemIR::ImportIRId::Cpp) {
    return not_imported;
  }
  const auto& file = *context_->import_irs().Get(ir_id).sem_ir;
  auto decl = SemIR::GetCanonicalFileAndInstId(
      &context_->sem_ir(),
      context_->classes().Get(class_id).first_owning_decl_id);
  auto is_same_class = [&](SemIR::ClassId file_class_id) {
    return SemIR::GetCanonicalFileAndInstId(
               &file, file.classes().Get(file_class_id).first_owning_decl_id) ==
           decl;
  };

  auto& imported = context_->cpp_context()->exported_operators().imported_impls;
  for (auto [impl_id, impl] : file.impls().enumerate()) {
    ExportedOperators::ImplInFile key(ir_id, impl_id);
    if (imported.Contains(key) || !FindOperatorMember(file, impl, op_kind_) ||
        SemIR::GetCanonicalFileAndInstId(&file, impl.latest_decl_id()).first !=
            &file) {
      continue;
    }
    auto self_class_id = GetSelfClassId(file, impl);
    if (!self_class_id.has_value() || !is_same_class(self_class_id)) {
      continue;
    }
    if (MissingCppTypeFinder(*context_, file, impl).IsNeededForOperator()) {
      not_imported.push_back({.impl = key, .self_class_id = class_id});
      continue;
    }
    ImportId(*context_, ir_id, impl_id);
    imported.Insert(key);
  }
  return not_imported;
}

auto OperatorFinder::FindImpls() -> llvm::SmallVector<FoundImpl> {
  llvm::SmallVector<FoundImpl> found;
  for (auto [impl_id, impl] : context_->impls().enumerate()) {
    if (!FindOperatorMember(context_->sem_ir(), impl, op_kind_) ||
        impl.witness_id == SemIR::ErrorInst::InstId) {
      continue;
    }
    if (auto self_class_id = GetSelfClassId(context_->sem_ir(), impl);
        self_class_id.has_value()) {
      found.push_back({.impl = {SemIR::ImportIRId::Local, impl_id},
                       .self_class_id = self_class_id});
    }
  }
  return found;
}

auto OperatorFinder::MakeUncallableCandidate(const FoundImpl& found,
                                             clang::CXXRecordDecl* record_decl,
                                             const SemIR::File& file,
                                             SemIR::LocId loc_id)
    -> std::optional<Candidate> {
  auto [ir_id, impl_id] = found.impl;
  auto operands = MapInterfaceOperandsToCpp(*context_, ir_id, file,
                                            file.impls().Get(impl_id));
  uncallable_.push_back({found.impl, operands});
  if (!operands) {
    return std::nullopt;
  }
  return Candidate{.impl = found.impl,
                   .self_class_id = found.self_class_id,
                   .loc_id = loc_id,
                   .op = {.kind = op_kind_, .record_decl = record_decl},
                   .operands = std::move(*operands)};
}

auto OperatorFinder::MakeCandidate(const FoundImpl& found,
                                   clang::CXXRecordDecl* record_decl)
    -> std::optional<Candidate> {
  auto [ir_id, impl_id] = found.impl;
  if (ir_id != SemIR::ImportIRId::Local) {
    const auto& file = *context_->import_irs().Get(ir_id).sem_ir;
    const auto& impl = file.impls().Get(impl_id);
    MissingCppTypeFinder finder(*context_, file, impl);
    if (finder.IsNeededForOperator()) {
      auto candidate = MakeUncallableCandidate(
          found, record_decl, file,
          SemIR::LocId(context_->import_ir_insts().Add(
              SemIR::ImportIRInst(ir_id, impl.latest_decl_id()))));
      if (candidate) {
        candidate->missing_name = finder.missing_name();
      }
      return candidate;
    }
    impl_id = ImportId(*context_, ir_id, impl_id);
  }
  const auto& impl = context_->impls().Get(impl_id);
  if (!impl.is_complete()) {
    return MakeUncallableCandidate(found, record_decl, context_->sem_ir(),
                                   SemIR::LocId(impl.latest_decl_id()));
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
  if (!fn_type || !context_->functions()
                       .Get(fn_type->function_id)
                       .self_param_id.has_value()) {
    return std::nullopt;
  }

  ExportedOperator op = {.kind = op_kind_,
                         .fn_type = *fn_type,
                         .member_name_id = op_name_id,
                         .impl_scope_id = impl.scope_id,
                         .record_decl = record_decl};
  auto operands = MapOperatorOperandsToCpp(*context_, loc_id, op);
  if (!operands) {
    return MakeUncallableCandidate(found, record_decl, context_->sem_ir(),
                                   loc_id);
  }
  return Candidate{.impl = {SemIR::ImportIRId::Local, impl_id},
                   .self_class_id = found.self_class_id,
                   .loc_id = loc_id,
                   .op = op,
                   .operands = std::move(*operands)};
}

auto OperatorFinder::FindMembers(SemIR::ClassId class_id,
                                 clang::CXXRecordDecl* record_decl)
    -> llvm::SmallVector<Candidate> {
  auto impls = ImportImpls(class_id);
  auto class_ir =
      GetClassDefiningIR(*context_, context_->classes().Get(class_id));
  for (const auto& found : FindImpls()) {
    auto ir_id = GetCanonicalImportIRInst(
                     *context_,
                     context_->impls().Get(found.impl.second).latest_decl_id())
                     .ir_id();
    if (found.self_class_id == class_id &&
        (ir_id == SemIR::ImportIRId::Local || ir_id == class_ir)) {
      impls.push_back(found);
    }
  }

  llvm::SmallVector<Candidate> candidates;
  for (const auto& found : impls) {
    if (auto candidate = MakeCandidate(found, record_decl)) {
      candidates.push_back(std::move(*candidate));
    }
  }
  return candidates;
}

auto OperatorFinder::HasChanged(
    llvm::ArrayRef<ExportedOperators::Uncallable> last,
    clang::CXXRecordDecl* record_decl) -> bool {
  return llvm::any_of(last, [&](const ExportedOperators::Uncallable& last) {
    auto candidate = MakeCandidate(
        {.impl = last.first, .self_class_id = SemIR::ClassId::None},
        record_decl);
    return candidate
               ? candidate->is_callable() || last.second != candidate->operands
               : last.second.has_value();
  });
}

// C++ can't have two operators with the same signature. Returns the one of
// these that it has: the one with no `const` operand. If there is not exactly
// one, C++ keeps the one that it has. If it has none, this returns null.
static auto ChooseOperator(
    llvm::ArrayRef<const Candidate*> same,
    llvm::function_ref<auto(const Candidate&)->bool> is_exported)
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
    if (is_exported(*candidate) && (!kept || kept->operands.has_const)) {
      kept = candidate;
    }
  }
  return non_const.size() == 1 ? non_const.front() : kept;
}

// Returns the C++ function of an operator, which is null if there was an error.
static auto GetOrExportOperator(Context& context, const Candidate& candidate,
                                bool is_callable, bool is_replacement)
    -> clang::FunctionDecl* {
  auto& state = context.cpp_context()->exported_operators();
  std::pair key(candidate.impl, candidate.op.kind);
  if (!is_callable) {
    // The parameter type changes when this file declares a missing type.
    const auto& cpp_types = candidate.operands.cpp_types;
    const auto* cpp_type =
        cpp_types.empty() ? nullptr : cpp_types.front().getTypePtr();
    return state.deleted_functions
        .Insert(std::pair(key, cpp_type),
                [&] {
                  return CreateDeletedOperator(
                      context, candidate.loc_id, candidate.op.record_decl,
                      candidate.op.kind, cpp_types, candidate.missing_name);
                })
        .value();
  }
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
  // The import of an impl can add others, so count them before.
  auto num_impls = static_cast<int>(context.impls().size());
  if (auto last = state.answers.Lookup(question);
      last && last.value().num_impls == num_impls) {
    auto uncallable = last.value().uncallable;
    if (!OperatorFinder(context, op_kind).HasChanged(uncallable, record_decl)) {
      return std::nullopt;
    }
  }

  llvm::SmallVector<clang::NamedDecl*> exported;
  auto class_info = SemIR::GetAsCarbonOwnedClass(context.sem_ir(), record_decl);
  // TODO: Support generic classes.
  if (!class_info || class_info->second.specific_id.has_value() ||
      context.classes()
          .Get(class_info->second.class_id)
          .generic_id.has_value()) {
    return exported;
  }
  OperatorFinder finder(context, op_kind);
  auto candidates =
      finder.FindMembers(class_info->second.class_id, record_decl);
  auto is_exported = [&](const Candidate& candidate) {
    return state.functions.Contains(std::pair(candidate.impl, op_kind));
  };
  for (const auto& candidate : candidates) {
    llvm::SmallVector<const Candidate*> same;
    for (const auto& other : candidates) {
      if (other.self_class_id == candidate.self_class_id &&
          other.operands.cpp_types == candidate.operands.cpp_types) {
        same.push_back(&other);
      }
    }
    // Without one, C++ can't tell which of them Carbon would call, so none can
    // be called.
    const auto* chosen = ChooseOperator(same, is_exported);
    if (&candidate != (chosen ? chosen : same.front())) {
      continue;
    }
    bool is_replacement = llvm::any_of(
        same, [&](const Candidate* other) { return is_exported(*other); });
    if (auto* function_decl = GetOrExportOperator(
            context, candidate, /*is_callable=*/chosen && chosen->is_callable(),
            is_replacement)) {
      exported.push_back(function_decl);
    }
  }
  state.answers.Update(
      question,
      {.num_impls = num_impls, .uncallable = std::move(finder).uncallable()});
  return exported;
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
