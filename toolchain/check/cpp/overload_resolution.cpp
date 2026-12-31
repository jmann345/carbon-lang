// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/overload_resolution.h"

#include <algorithm>
#include <utility>

#include "clang/AST/ASTContext.h"
#include "clang/AST/Attr.h"
#include "clang/AST/DeclCXX.h"
#include "clang/AST/Expr.h"
#include "clang/Basic/DiagnosticSema.h"
#include "clang/Basic/TargetInfo.h"
#include "clang/Sema/Initialization.h"
#include "clang/Sema/Overload.h"
#include "clang/Sema/Sema.h"
#include "llvm/ADT/ArrayRef.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/TargetParser/Triple.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/cpp/access.h"
#include "toolchain/check/cpp/call.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/location.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/cpp/thunk.h"
#include "toolchain/check/cpp/type_mapping.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/parse/node_kind.h"
#include "toolchain/sem_ir/clang_decl.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/name_scope.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// Map a Carbon name into a C++ name. An overload set is only imported by
// looking up an identifier in C++, so its name is always an identifier.
static auto GetCppName(Context& context, SemIR::NameId name_id)
    -> clang::DeclarationName {
  auto* identifier_info = GetClangIdentifierInfo(context, name_id);
  CARBON_CHECK(identifier_info, "non-identifier overload set name {0}",
               name_id);
  return clang::DeclarationName(identifier_info);
}

// Adds the given overload candidates to the candidate set.
static auto AddOverloadCandidates(
    Context& context, clang::OverloadCandidateSet& candidate_set,
    const clang::UnresolvedSet<4>& functions,
    llvm::ArrayRef<SemIR::InstId> template_arg_ids, clang::Expr* self_arg,
    llvm::ArrayRef<clang::Expr*> args) -> void {
  clang::Sema& sema = context.clang_sema();

  constexpr bool SuppressUserConversions = false;
  constexpr bool PartialOverloading = false;

  for (auto found_decl : functions.pairs()) {
    auto* decl = found_decl->getUnderlyingDecl();

    // Form an explicit template argument list if needed. Note that this is done
    // per-candidate, as the conversions performed on the template arguments
    // differ based on the corresponding template parameters.
    auto* template_decl = dyn_cast<clang::FunctionTemplateDecl>(decl);
    clang::TemplateArgumentListInfo explicit_template_arg_storage;
    clang::TemplateArgumentListInfo* explicit_template_args = nullptr;
    if (!template_arg_ids.empty()) {
      if (!template_decl) {
        continue;
      }
      if (!ConvertArgsToTemplateArgs(context, template_decl, template_arg_ids,
                                     explicit_template_arg_storage,
                                     /*diagnose=*/false)) {
        continue;
      }
      explicit_template_args = &explicit_template_arg_storage;
    }

    auto* fn_decl = template_decl ? template_decl->getTemplatedDecl()
                                  : cast<clang::FunctionDecl>(decl);
    if (IsObjectMemberFunction(*fn_decl)) {
      auto* method_decl = cast<clang::CXXMethodDecl>(fn_decl);
      clang::QualType self_type;
      clang::Expr::Classification self_classification;
      if (self_arg) {
        self_type = self_arg->getType();
        self_classification = self_arg->Classify(sema.Context);
      }
      if (template_decl) {
        sema.AddMethodTemplateCandidate(
            template_decl, found_decl,
            cast<clang::CXXRecordDecl>(template_decl->getDeclContext()),
            explicit_template_args, self_type, self_classification, args,
            candidate_set, SuppressUserConversions, PartialOverloading);
      } else if (method_decl->isOverloadedOperator()) {
        sema.AddMemberOperatorCandidates(method_decl->getOverloadedOperator(),
                                         candidate_set.getLocation(), args,
                                         candidate_set);
      } else {
        sema.AddMethodCandidate(method_decl, found_decl,
                                method_decl->getParent(), self_type,
                                self_classification, args, candidate_set,
                                SuppressUserConversions, PartialOverloading);
      }
    } else if (template_decl) {
      sema.AddTemplateOverloadCandidate(
          template_decl, found_decl, explicit_template_args, args,
          candidate_set, SuppressUserConversions, PartialOverloading);
    } else {
      sema.AddOverloadCandidate(fn_decl, found_decl, args, candidate_set,
                                SuppressUserConversions, PartialOverloading);
    }
  }
}

auto CheckCppOverloadAccess(
    Context& context, SemIR::LocId loc_id, clang::DeclAccessPair overload,
    SemIR::KnownInstId<SemIR::FunctionDecl> overload_inst_id,
    SemIR::NameScopeId parent_scope_id) -> void {
  SemIR::AccessKind member_access_kind = MapCppAccess(overload);
  if (member_access_kind == SemIR::AccessKind::Public) {
    return;
  }

  auto function_id = context.insts().Get(overload_inst_id).function_id;
  auto& function = context.functions().Get(function_id);
  if (!parent_scope_id.has_value()) {
    parent_scope_id = function.parent_scope_id;
  }

  auto name_scope_const_id = context.constant_values().Get(
      context.name_scopes().Get(parent_scope_id).inst_id());
  SemIR::AccessKind allowed_access_kind =
      GetHighestAllowedAccess(context, name_scope_const_id);
  if (const auto* shadow =
          dyn_cast<clang::ConstructorUsingShadowDecl>(overload.getDecl())) {
    // C++ checks the access to an inherited constructor as a member of the base
    // class. What can access every member of the derived class can use it if it
    // is protected, but not if it is private.
    // TODO: Also ask about the classes between the two, and about the friends
    // of a base class that isn't complete.
    const auto* base_decl =
        cast<clang::CXXRecordDecl>(shadow->getTargetDecl()->getDeclContext());
    auto base_type_id =
        ImportCppType(context, loc_id,
                      context.ast_context().getCanonicalTagType(base_decl))
            .type_id;
    allowed_access_kind =
        std::max(std::min(allowed_access_kind, SemIR::AccessKind::Protected),
                 GetHighestAllowedAccess(
                     context, context.types().GetConstantId(base_type_id)));
  }
  CheckAccess(context, loc_id, SemIR::LocId(overload_inst_id), function.name_id,
              member_access_kind,
              /*is_parent_access=*/false,
              {.constant_id = name_scope_const_id,
               .highest_allowed_access = allowed_access_kind});
}

auto GetSelectedCppFunction(Context& context, clang::SourceLocation loc,
                            clang::DeclAccessPair found_decl,
                            clang::FunctionDecl* function)
    -> clang::FunctionDecl* {
  if (auto* shadow =
          dyn_cast<clang::ConstructorUsingShadowDecl>(found_decl.getDecl())) {
    return context.clang_sema().findInheritingConstructor(
        loc, cast<clang::CXXConstructorDecl>(function), shadow);
  }
  return function;
}

// Computes the passing mode for a C++ function parameter that is a reference.
static auto ComputePassingModeForReferenceBinding(
    const clang::StandardConversionSequence& scs)
    -> SemIR::ClangDeclSignature::PassingMode {
  CARBON_CHECK(scs.ReferenceBinding);
  auto pointee_type = scs.getToType(2);
  if (pointee_type.isConstQualified() ||
      (scs.IsLvalueReference && scs.BindsToRvalue)) {
    // Reference to const is always mapped to Carbon pass by value. A non-const
    // lvalue reference bound to an rvalue only happens when initializing an
    // object parameter with no ref-qualifier from an rvalue, which we also
    // model as pass-by-value.
    return SemIR::ClangDeclSignature::PassingMode::ByValue;
  }
  // Rvalue reference to non-const is passed as a `var` to force a copy or move
  // in the caller. Lvalue reference to non-const is passed by reference.
  return scs.IsLvalueReference ? SemIR::ClangDeclSignature::PassingMode::ByRef
                               : SemIR::ClangDeclSignature::PassingMode::ByVar;
}

// Clang determines whether these constructors are deleted or nontrivial
// when it declares them.
static auto NeedsConstructorResolution(const clang::CXXRecordDecl& record)
    -> bool {
  return (record.needsImplicitMoveConstructor() &&
          record.needsOverloadResolutionForMoveConstructor()) ||
         (record.needsImplicitCopyConstructor() &&
          record.needsOverloadResolutionForCopyConstructor());
}

// Returns whether move-construction of type `type` is known to be equivalent to
// a copy. If so, it's safe to map C++ pass-by-value into Carbon pass-by-value
// instead of pass-by-var.
static auto IsMoveEquivalentToCopy(clang::QualType type) {
  // We can pass by copy instead of by move if:
  // - The type is not a class type.
  auto* record_decl = type->getAsCXXRecordDecl();
  if (!record_decl) {
    return true;
  }
  // An exported Carbon class is defined on demand by the external AST source,
  // and an xvalue argument of its type completes nothing in overload
  // resolution, so complete it before reading its special members.
  if (!record_decl->isCompleteDefinition() &&
      record_decl->hasExternalLexicalStorage()) {
    record_decl->getASTContext().getExternalSource()->CompleteType(record_decl);
  }
  // The argument is an xvalue of the class type, which a class without a
  // definition cannot have.
  CARBON_CHECK(record_decl->hasDefinition(),
               "Incomplete class type of an xvalue argument");

  if (NeedsConstructorResolution(*record_decl)) {
    return false;
  }

  // - The move constructor is defaulted and deleted or non-existent, in
  //   which case overload resolution for a move will call the copy
  //   constructor.
  if (!record_decl->hasMoveConstructor() ||
      (!record_decl->hasUserDeclaredMoveConstructor() &&
       record_decl->defaultedMoveConstructorIsDeleted())) {
    return true;
  }

  // - Both move and copy are trivial and not deleted, in which case they
  //   are equivalent.
  if (record_decl->hasTrivialMoveConstructor() &&
      !record_decl->defaultedMoveConstructorIsDeleted() &&
      record_decl->hasTrivialCopyConstructor() &&
      !record_decl->defaultedCopyConstructorIsDeleted()) {
    return true;
  }

  // Otherwise we need a move, so we pass by var.
  return false;
}

auto GetPassingModeForCppParameter(const clang::ImplicitConversionSequence& ics,
                                   const clang::Expr* arg_expr)
    -> SemIR::ClangDeclSignature::PassingMode {
  if (ics.isStandard()) {
    const auto& scs = ics.Standard;
    if (scs.ReferenceBinding) {
      return ComputePassingModeForReferenceBinding(scs);
    }

    // Most standard conversions can be mapped to Carbon pass by value. The
    // exception is where the source is an initializing expression of record
    // type, which we map to pass by var, unless a copy would do the same thing.
    if (arg_expr->isXValue() && !IsMoveEquivalentToCopy(arg_expr->getType())) {
      return SemIR::ClangDeclSignature::PassingMode::ByVar;
    }

    return SemIR::ClangDeclSignature::PassingMode::ByValue;
  }

  if (ics.isUserDefined()) {
    const auto& ucs = ics.UserDefined;
    if (ucs.After.ReferenceBinding) {
      return ComputePassingModeForReferenceBinding(ucs.After);
    }

    const auto* ctor =
        dyn_cast_or_null<clang::CXXConstructorDecl>(ucs.ConversionFunction);
    if (ctor && ctor->isCopyConstructor()) {
      // Overload resolution wanted to call a copy constructor to initialize
      // this parameter. Pass by value instead; we'll copy in the thunk.
      return SemIR::ClangDeclSignature::PassingMode::ByValue;
    }

    // We're calling a user-defined conversion, so we're performing
    // initialization. Pass by move unless the type being initialized doesn't
    // distinguish moves and copies.
    return IsMoveEquivalentToCopy(ucs.After.getToType(2))
               ? SemIR::ClangDeclSignature::PassingMode::ByValue
               : SemIR::ClangDeclSignature::PassingMode::ByVar;
  }

  // TODO: Support ellipsis conversion sequences.
  CARBON_FATAL("Unexpected kind of implicit conversion sequence");
}

// Returns the passing mode for an argument whose conversion to the type of
// `param` is ambiguous for overload resolution. As in Clang, the initialization
// of the parameter decides whether that is an error, which this diagnoses. It
// also considers functions that overload resolution doesn't, such as the
// constructors of the class for a reference.
static auto GetPassingModeForAmbiguousArgument(Context& context,
                                               clang::SourceLocation loc,
                                               clang::ParmVarDecl* param,
                                               clang::Expr* arg_expr)
    -> std::optional<SemIR::ClangDeclSignature::PassingMode> {
  if (auto arg_loc = arg_expr->getBeginLoc(); arg_loc.isValid()) {
    loc = arg_loc;
  }
  auto& sema = context.clang_sema();
  auto entity = clang::InitializedEntity::InitializeParameter(
      context.ast_context(), param);
  auto kind = clang::InitializationKind::CreateCopy(
      loc, /*EqualLoc=*/clang::SourceLocation());
  clang::InitializationSequence init(sema, entity, kind, arg_expr);
  // For a reference, the initialization can succeed with an ambiguous step.
  // Only performing it reports that.
  if (init.Failed() || llvm::any_of(init.steps(), [](const auto& step) {
        return step.Kind ==
                   clang::InitializationSequence::SK_ConversionSequence &&
               step.ICS->isAmbiguous();
      })) {
    auto result = init.Perform(sema, entity, kind, arg_expr);
    CARBON_CHECK(result.isInvalid(), "Ambiguous conversion initialized `{0}`",
                 param->getType().getAsString());
    return std::nullopt;
  }

  // The parameter is, or refers to, an object that the conversion makes.
  auto type = param->getType();
  bool by_value = type->isReferenceType()
                      ? type->getPointeeType().isConstQualified()
                      : IsMoveEquivalentToCopy(type);
  return by_value ? SemIR::ClangDeclSignature::PassingMode::ByValue
                  : SemIR::ClangDeclSignature::PassingMode::ByVar;
}

auto ComputeClangDeclSignatureFromBestViableFunction(
    Context& context, clang::SourceLocation loc,
    clang::OverloadCandidateSet::iterator candidate, clang::Expr* self_expr,
    llvm::ArrayRef<clang::Expr*> arg_exprs,
    SemIR::ClangDeclSignature::Kind kind) -> SemIR::ClangDeclSignatureId {
  // Arguments matching the ellipsis have no parameter to import. Build
  // the fixed signature so the importer can diagnose the variadic function.
  if (candidate->Function->isVariadic()) {
    arg_exprs =
        arg_exprs.take_front(candidate->Function->getNumNonObjectParams());
  }

  SemIR::ClangDeclSignature signature;
  signature.kind = kind;
  signature.num_params = static_cast<int32_t>(arg_exprs.size());
  signature.passing_modes.reserve(signature.num_params);

  if (IsObjectMemberFunction(*candidate->Function)) {
    const auto* method = cast<clang::CXXMethodDecl>(candidate->Function);
    if (!self_expr) {
      context.clang_sema().Diag(loc,
                                clang::diag::err_member_call_without_object)
          << method->isExplicitObjectMemberFunction();
      return SemIR::ClangDeclSignatureId::None;
    }
    // Only an explicit object parameter can have a user-defined conversion.
    if (candidate->Conversions[0].isAmbiguous()) {
      auto passing_mode = GetPassingModeForAmbiguousArgument(
          context, loc, candidate->Function->getParamDecl(0), self_expr);
      if (!passing_mode) {
        return SemIR::ClangDeclSignatureId::None;
      }
      signature.self_passing_mode = *passing_mode;
    } else {
      signature.self_passing_mode =
          GetPassingModeForCppParameter(candidate->Conversions[0], self_expr);
    }
  }

  for (auto [i, arg_expr] : llvm::enumerate(arg_exprs)) {
    // Compute which conversion sequence corresponds to this argument.
    // TODO: Clang should expose a way to compute this.
    int conversion_index = i;
    if (isa<clang::CXXMethodDecl>(candidate->Function) &&
        !isa<clang::CXXConstructorDecl>(candidate->Function)) {
      // Methods (both static and non-static, but not constructors) get an
      // object parameter conversion at index 0.
      ++conversion_index;
    }

    const auto& conversion = candidate->Conversions[conversion_index];
    if (conversion.isAmbiguous()) {
      auto passing_mode = GetPassingModeForAmbiguousArgument(
          context, loc, candidate->Function->getNonObjectParameter(i),
          arg_expr);
      if (!passing_mode) {
        return SemIR::ClangDeclSignatureId::None;
      }
      signature.passing_modes.push_back(*passing_mode);
      continue;
    }
    signature.passing_modes.push_back(
        GetPassingModeForCppParameter(conversion, arg_expr));
  }

  return context.clang_decl_signatures().Add(std::move(signature));
}

// The prepared storage proof currently covers direct calls on Linux x86-64
// SysV. Clang lowers the selected function's actual return type.
static auto SupportsPreparedCall(Context& context, SemIR::LocId loc,
                                 const clang::OverloadCandidate& best) -> bool {
  const auto& fn = *best.Function;
  const auto& ast = context.ast_context();
  const auto& target = ast.getTargetInfo();
  const auto& triple = target.getTriple();
  auto kind = fn.getTemplatedKind();
  const auto* proto = fn.getType()->getAs<clang::FunctionProtoType>();
  return loc.kind() == SemIR::LocId::Kind::NodeId &&
         loc.node_id().has_value() && !loc.is_desugared() &&
         context.parse_tree().node_kind(loc.node_id()) ==
             Parse::NodeKind::CallExpr &&
         !IsCatchingCallSite(context, loc) && !context.delayed_action_depth() &&
         context.scope_stack().IsInFunctionScope() &&
         context.scope_stack().IsCleanupScope() &&
         !context.scope_stack().PeekSpecificId().has_value() &&
         &fn.getASTContext() == &ast &&
         triple.getArch() == llvm::Triple::x86_64 && triple.isOSLinux() &&
         triple.isOSBinFormatELF() && target.getCXXABI().isItaniumFamily() &&
         target.getPointerWidth(clang::LangAS::Default) == 64 &&
         target.getLongWidth() == 64 && ast.getLangOpts().CPlusPlus17 &&
         ast.getLangOpts().Sanitize.empty() && !isa<clang::CXXMethodDecl>(fn) &&
         !fn.isOverloadedOperator() && !fn.isConstexpr() &&
         (kind == clang::FunctionDecl::TK_NonTemplate ||
          kind == clang::FunctionDecl::TK_FunctionTemplateSpecialization) &&
         !fn.isDependentContext() && proto &&
         !proto->isInstantiationDependentType() &&
         proto->getCallConv() == clang::CC_C &&
         !proto->hasExtParameterInfos() && !fn.isVariadic() &&
         fn.getNumParams() == best.Conversions.size() && !fn.isNoReturn() &&
         !proto->getNoReturnAttr() &&
         llvm::all_of(fn.attrs(), [](const auto* attr) {
           return isa<clang::AliasAttr, clang::IFuncAttr, clang::NoInlineAttr,
                      clang::WarnUnusedResultAttr>(attr);
         });
}

// Clang also sees borrowed ephemeral references as xvalues. Require an
// initializer whose own storage the caller can still replace with VarStorage.
static auto GetPreparedInitializerSlot(Context& context, SemIR::InstId id,
                                       SemIR::TypeId type_id) -> SemIR::InstId {
  const auto& ir = context.sem_ir();
  if (ir.insts().Get(id).type_id() != type_id) {
    return SemIR::InstId::None;
  }
  if (auto converted = ir.insts().TryGetAs<SemIR::Converted>(id)) {
    // Builtin struct-to-class conversion records the original expression for
    // tooling. Only its ClassInit result determines the object's storage.
    id = converted->result_id;
    if (!ir.insts().Is<SemIR::ClassInit>(id) ||
        ir.insts().Get(id).type_id() != type_id) {
      return SemIR::InstId::None;
    }
  }
  // A C++ thunk's MarkInPlaceInit names the exact destination passed by
  // address to the thunk. The thunk call itself returns the empty tuple.
  if (!ir.insts()
           .IsOneOf<SemIR::Call, SemIR::MarkInPlaceInit, SemIR::ClassInit>(
               id) ||
      !SemIR::IsInitializerCategory(SemIR::GetExprCategory(ir, id))) {
    return SemIR::InstId::None;
  }
  // A folded ClassInit still has its own destination. Lowering copies the
  // constant representation into the caller's mutable storage.
  auto value = ir.constant_values().Get(id);
  if (value.is_constant() &&
      (!ir.insts().Is<SemIR::ClassInit>(id) || !value.is_concrete() ||
       value == SemIR::ErrorInst::ConstantId ||
       SemIR::RefersToTemporary(ir, ir.constant_values().GetInstId(value)))) {
    return SemIR::InstId::None;
  }
  auto slot_id =
      SemIR::FindStorageArgForInitializer(ir, id, /*allow_transitive=*/false);
  auto slot = ir.insts().TryGetAsIfValid<SemIR::TemporaryStorage>(slot_id);
  return slot && slot->type_id == type_id ? slot_id : SemIR::InstId::None;
}

static auto GetPreparedSlot(Context& context, const clang::FunctionDecl& fn,
                            unsigned i,
                            const clang::ImplicitConversionSequence& conversion,
                            const clang::Expr& arg, SemIR::InstId id,
                            SemIR::ClangDeclSignature::PassingMode mode)
    -> SemIR::InstId {
  const auto& param = *fn.getParamDecl(i);
  auto type = param.getType().getCanonicalType();
  type.removeLocalConst();
  const auto* tag = type->getAsCXXRecordDecl();
  auto* record = tag ? tag->getDefinition() : nullptr;
  if (!arg.isXValue() || !conversion.isStandard() || param.hasAttrs() ||
      type.hasQualifiers() || !record || record->isInvalidDecl() ||
      !clang::ASTContext::hasSameType(type, arg.getType())) {
    return SemIR::InstId::None;
  }
  const auto& scs = conversion.Standard;
  const auto* ctor = scs.CopyConstructor;
  const auto& ast = context.ast_context();
  if (scs.ReferenceBinding || scs.FromBracedInitList ||
      scs.First != clang::ICK_Identity || !scs.isIdentityConversion() ||
      (ctor &&
       (!ctor->isImplicit() || !ctor->isTrivial() || ctor->isDeleted() ||
        ctor->getAccess() != clang::AS_public ||
        ctor->getParent()->getCanonicalDecl() != record->getCanonicalDecl())) ||
      !record->isStandardLayout() || record->getNumBases() != 0 ||
      record->getArgPassingRestrictions() !=
          clang::RecordArgPassingKind::CannotPassInRegs ||
      type.isDestructedType() != clang::QualType::DK_cxx_destructor ||
      record->isParamDestroyedInCallee() ||
      ast.getTypeAlign(type) > ast.getTargetInfo().getSuitableAlign()) {
    return SemIR::InstId::None;
  }
  const auto* dtor = record->getDestructor();
  const auto& ir = context.sem_ir();
  auto owned = SemIR::GetAsCarbonOwnedClass(ir, record);
  if (!owned || owned->second.specific_id.has_value() || !dtor ||
      dtor->isDeleted() || dtor->getAccess() != clang::AS_public ||
      dtor->getType()
              ->castAs<clang::FunctionProtoType>()
              ->getExceptionSpecType() != clang::EST_BasicNoexcept) {
    return SemIR::InstId::None;
  }

  const auto& cls = ir.classes().Get(owned->second.class_id);
  auto t = owned->first;
  if (cls.is_union || cls.is_choice || cls.is_dynamic ||
      cls.adapt_id.has_value() || !t.is_concrete() ||
      !ir.types().IsComplete(t) ||
      SemIR::InitRepr::ForType(ir, t).kind != SemIR::InitRepr::InPlace) {
    return SemIR::InstId::None;
  }
  // Canonicalization erases a typedef's alignment. The selected and imported
  // declarations can use different spellings of the same parameter.
  const auto& layout = ir.types().GetCompleteTypeInfo(t).object_layout;
  for (const auto* decl : fn.redecls()) {
    auto info = ast.getTypeInfoInChars(decl->getParamDecl(i)->getType());
    if (info.Width.getQuantity() != layout.size.bytes() ||
        info.Align.getQuantity() != layout.alignment.bytes()) {
      return SemIR::InstId::None;
    }
  }
  auto slot_id = GetPreparedInitializerSlot(context, id, t);
  if (!slot_id.has_value()) {
    return SemIR::InstId::None;
  }

  // Mutable record fields can leave the implicit copy constructor unresolved.
  // Recheck the mode even if an earlier argument of the same type has
  // already caused Clang to declare the constructors.
  using Mode = SemIR::ClangDeclSignature::PassingMode;
  if (mode == Mode::ByVar) {
    if (NeedsConstructorResolution(*record)) {
      context.clang_sema().LookupConstructors(record);
      if (record->isInvalidDecl()) {
        return SemIR::InstId::None;
      }
    }
    mode = GetPassingModeForCppParameter(conversion, &arg);
  }
  if (mode != Mode::ByValue || !record->hasSimpleCopyConstructor() ||
      !record->hasTrivialCopyConstructor() ||
      (record->hasMoveConstructor() && !record->hasSimpleMoveConstructor())) {
    return SemIR::InstId::None;
  }
  return slot_id;
}

// Ordinary arguments still use Clang's parameter initialization. Check the
// conversion seen at overload resolution. This does not prove the thunk's
// initialization is nonthrowing: a constructor template can win for the
// lvalue it passes, even for a trivially copyable class.
static auto CanForwardArgument(
    Context& context, const clang::ParmVarDecl& param,
    const clang::ImplicitConversionSequence& conversion, const clang::Expr& arg,
    SemIR::ClangDeclSignature::PassingMode mode, SemIR::InstId id,
    llvm::ArrayRef<SemIR::InstId> prepared) -> bool {
  using Mode = SemIR::ClangDeclSignature::PassingMode;
  auto type = param.getType();
  if (param.hasAttrs() || !conversion.isStandard() || arg.getType().isNull() ||
      type.getNonReferenceType().isVolatileQualified() ||
      !clang::ASTContext::hasSameUnqualifiedType(type.getNonReferenceType(),
                                                 arg.getType())) {
    return false;
  }
  const auto& scs = conversion.Standard;
  if (scs.FromBracedInitList) {
    return false;
  }
  if (scs.ReferenceBinding) {
    // A direct binding to an existing object needs no extra lifetime.
    // This includes const references, which use the Carbon value convention.
    if (!type->isLValueReferenceType() || !scs.DirectBinding) {
      return false;
    }
    if (!scs.BindsToRvalue) {
      return arg.isLValue();
    }
    // An initializer can also supply a borrow. Require its own storage,
    // since Clang also sees ephemeral subobject references as xvalues.
    if (mode != Mode::ByValue ||
        !type.getNonReferenceType().isConstQualified() || !arg.isXValue() ||
        scs.CopyConstructor) {
      return false;
    }
    const auto& ir = context.sem_ir();
    auto arg_type = ir.insts().Get(id).type_id();
    auto slot = GetPreparedInitializerSlot(context, id, arg_type);
    return slot.has_value() && !llvm::is_contained(prepared, slot) &&
           ir.types().IsComplete(arg_type) &&
           SemIR::ValueRepr::ForType(ir, arg_type).kind ==
               SemIR::ValueRepr::Pointer;
  }
  if (mode != Mode::ByValue || !scs.isIdentityConversion() ||
      (scs.First != clang::ICK_Identity &&
       scs.First != clang::ICK_Lvalue_To_Rvalue) ||
      type->isIncompleteType() || type.isDestructedType() ||
      !type.isTriviallyCopyableType(context.ast_context()) ||
      (scs.CopyConstructor && !scs.CopyConstructor->isTrivial())) {
    return false;
  }
  // A trivial C++ declaration alone does not prove a Carbon class copy
  // or destruction is trivial.
  auto* record = type->getAsCXXRecordDecl();
  return !record || !SemIR::GetAsCarbonOwnedClass(context.sem_ir(), record);
}

// Change the signature only if every argument has a valid passing mode.
static auto GetPreparedSignature(Context& context,
                                 const clang::OverloadCandidate& best,
                                 llvm::ArrayRef<SemIR::InstId> ids,
                                 llvm::ArrayRef<clang::Expr*> args,
                                 SemIR::ClangDeclSignatureId original_id)
    -> SemIR::ClangDeclSignatureId {
  using Mode = SemIR::ClangDeclSignature::PassingMode;
  auto signature = context.clang_decl_signatures().Get(original_id);
  llvm::SmallVector<SemIR::InstId, 2> slots;
  for (auto [i, id] : llvm::enumerate(ids)) {
    auto& mode = signature.passing_modes[i];
    auto slot = GetPreparedSlot(context, *best.Function, i, best.Conversions[i],
                                *args[i], id, mode);
    if (slot.has_value()) {
      if (llvm::is_contained(slots, slot)) {
        return original_id;
      }
      slots.push_back(slot);
      mode = Mode::ByPrepared;
    }
  }
  if (slots.empty()) {
    return original_id;
  }
  for (auto [i, mode] : llvm::enumerate(signature.passing_modes)) {
    if (mode != Mode::ByPrepared &&
        !CanForwardArgument(context, *best.Function->getParamDecl(i),
                            best.Conversions[i], *args[i], mode, ids[i],
                            slots)) {
      return original_id;
    }
  }
  return context.clang_decl_signatures().Add(std::move(signature));
}

auto PerformCppOverloadResolution(
    Context& context, SemIR::LocId loc_id, SemIR::InstId callee_expr_id,
    const SemIR::CppOverloadSet& overload_set,
    llvm::ArrayRef<SemIR::InstId> template_arg_ids, SemIR::InstId self_id,
    llvm::ArrayRef<SemIR::InstId> arg_ids) -> SemIR::InstId {
  // Register a context scope to flush any Clang diagnostics when we return.
  // This is important to ensure that Clang diagnostics are properly interleaved
  // with Carbon diagnostics.
  Diagnostics::ContextScope diagnostic_context(&context.emitter(),
                                               [](auto& /*builder*/) {});

  // Map Carbon call argument types to C++ types.
  clang::Expr* self_expr = nullptr;
  if (self_id.has_value()) {
    self_expr = InventClangArg(context, self_id);
    if (!self_expr) {
      return SemIR::ErrorInst::InstId;
    }
  }
  auto maybe_arg_exprs = InventClangArgs(context, arg_ids);
  if (!maybe_arg_exprs.has_value()) {
    return SemIR::ErrorInst::InstId;
  }
  auto& arg_exprs = *maybe_arg_exprs;

  // What a diagnostic about the call marks is the callee, not the call: the
  // message names the callee, and the arguments it was given are described by
  // the notes hanging off each candidate. This is where Clang points such a
  // diagnostic too.
  clang::CharSourceRange callee_range =
      GetCppRange(context, SemIR::LocId(callee_expr_id));
  clang::SourceLocation loc = callee_range.getBegin();

  // Add candidate functions from the name lookup.
  const auto& rewrite_info = overload_set.operator_rewrite_info;
  clang::OverloadCandidateSet candidate_set(
      loc,
      rewrite_info.original_operator
          ? clang::OverloadCandidateSet::CandidateSetKind::CSK_Operator
          : clang::OverloadCandidateSet::CandidateSetKind::CSK_Normal,
      clang::OverloadCandidateSet::OperatorRewriteInfo(
          rewrite_info.original_operator, rewrite_info.op_loc,
          rewrite_info.allow_rewritten_candidates));

  AddOverloadCandidates(context, candidate_set,
                        overload_set.candidate_functions, template_arg_ids,
                        self_expr, arg_exprs);

  // Find best viable function among the candidates.
  clang::Sema& sema = context.clang_sema();
  clang::OverloadCandidateSet::iterator best_viable_fn;
  clang::OverloadingResult overloading_result =
      candidate_set.BestViableFunction(sema, loc, best_viable_fn);

  switch (overloading_result) {
    case clang::OverloadingResult::OR_Success: {
      CARBON_CHECK(best_viable_fn->Function);
      CARBON_CHECK(!best_viable_fn->RewriteKind);
      SemIR::ClangDeclSignatureId signature_id =
          ComputeClangDeclSignatureFromBestViableFunction(
              context, loc, best_viable_fn, self_expr, arg_exprs);
      if (!signature_id.has_value()) {
        return SemIR::ErrorInst::InstId;
      }

      if (!self_expr && !arg_ids.empty() &&
          arg_ids.size() == arg_exprs.size() &&
          arg_ids.size() == best_viable_fn->Function->getNumParams() &&
          SupportsPreparedCall(context, loc_id, *best_viable_fn)) {
        signature_id = GetPreparedSignature(context, *best_viable_fn, arg_ids,
                                            arg_exprs, signature_id);
      }

      auto* function = GetSelectedCppFunction(
          context, loc, best_viable_fn->FoundDecl, best_viable_fn->Function);
      if (function->isDeleted() &&
          sema.DiagnoseUseOfOverloadedDecl(function, loc)) {
        return SemIR::ErrorInst::InstId;
      }
      SemIR::InstId result_id =
          ImportCppFunctionDecl(context, loc_id, function, signature_id);
      if (result_id != SemIR::ErrorInst::InstId) {
        CheckCppOverloadAccess(
            context, loc_id, best_viable_fn->FoundDecl,
            context.insts().GetAsKnownInstId<SemIR::FunctionDecl>(result_id),
            overload_set.parent_scope_id);
      }
      return result_id;
    }
    case clang::OverloadingResult::OR_No_Viable_Function: {
      candidate_set.NoteCandidates(
          clang::PartialDiagnosticAt(
              loc, sema.PDiag(clang::diag::err_ovl_no_viable_function_in_call)
                       << GetCppName(context, overload_set.name_id)
                       << callee_range),
          sema, clang::OCD_AllCandidates, arg_exprs);
      return SemIR::ErrorInst::InstId;
    }
    case clang::OverloadingResult::OR_Ambiguous: {
      candidate_set.NoteCandidates(
          clang::PartialDiagnosticAt(
              loc, sema.PDiag(clang::diag::err_ovl_ambiguous_call)
                       << GetCppName(context, overload_set.name_id)
                       << callee_range),
          sema, clang::OCD_AmbiguousCandidates, arg_exprs);
      return SemIR::ErrorInst::InstId;
    }
    case clang::OverloadingResult::OR_Deleted: {
      // This is what `Sema::DiagnoseUseOfDeletedFunction` emits. That takes the
      // callee's range as a `SourceRange`, whose end Clang would find by lexing
      // the last Carbon token as C++.
      clang::StringLiteral* deleted_message =
          best_viable_fn->Function->getDeletedMessage();
      candidate_set.NoteCandidates(
          clang::PartialDiagnosticAt(
              loc, sema.PDiag(clang::diag::err_ovl_deleted_call)
                       << /*IsMember=*/false
                       << GetCppName(context, overload_set.name_id)
                       << (deleted_message != nullptr)
                       << (deleted_message ? deleted_message->getString()
                                           : llvm::StringRef())
                       << callee_range),
          sema, clang::OCD_AllCandidates, arg_exprs);
      return SemIR::ErrorInst::InstId;
    }
  }
}

}  // namespace Carbon::Check
