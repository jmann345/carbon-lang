// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/class.h"

#include <algorithm>
#include <tuple>

#include "llvm/ADT/STLExtras.h"
#include "toolchain/check/context.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/cpp/export.h"
#include "toolchain/check/custom_witness.h"
#include "toolchain/check/decl_name_stack.h"
#include "toolchain/check/diagnostic_helpers.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/full_pattern_stack.h"
#include "toolchain/check/function.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/impl.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/merge.h"
#include "toolchain/check/modifiers.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/pattern.h"
#include "toolchain/check/pattern_match.h"
#include "toolchain/check/thunk.h"
#include "toolchain/check/type.h"
#include "toolchain/diagnostics/format_providers.h"
#include "toolchain/parse/node_ids.h"
#include "toolchain/sem_ir/builtin_function_kind.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

auto BuildClassOrUnionDecl(Context& context, Parse::AnyClassDeclId node_id,
                           bool is_definition, NameComponent name,
                           DeclIntroducerState introducer,
                           Lex::TokenKind decl_kind)
    -> std::tuple<SemIR::ClassId, SemIR::InstId> {
  CARBON_CHECK(
      decl_kind == Lex::TokenKind::Class || decl_kind == Lex::TokenKind::Union,
      "Unexpected declaration kind {0}", decl_kind);
  const bool is_union = decl_kind == Lex::TokenKind::Union;
  auto name_context = context.decl_name_stack().FinishName(name);

  // Process modifiers. A union is implicitly final, so it takes neither
  // `abstract` nor `base` (docs/design/unions.md, "Union members").
  auto [_, parent_scope_inst] =
      context.name_scopes().GetInstIfValid(name_context.parent_scope_id);
  CheckAccessModifiersOnDecl(context, introducer, parent_scope_inst);
  auto always_acceptable_modifiers =
      KeywordModifierSet::Access | KeywordModifierSet::Extern;
  LimitModifiersOnDecl(
      context, introducer,
      is_union ? always_acceptable_modifiers
               : always_acceptable_modifiers | KeywordModifierSet::Class);
  if (!is_definition) {
    LimitModifiersOnNotDefinition(context, introducer,
                                  always_acceptable_modifiers);
  }
  RestrictExternModifierOnDecl(context, introducer, parent_scope_inst,
                               is_definition);

  bool is_extern = introducer.modifier_set.HasAnyOf(KeywordModifierSet::Extern);
  if (introducer.extern_library.has_value()) {
    context.TODO(node_id, "extern library");
  }
  auto inheritance_kind =
      is_union ? SemIR::Class::Final
               : introducer.modifier_set.ToEnum<SemIR::Class::InheritanceKind>()
                     .Case(KeywordModifierSet::Abstract, SemIR::Class::Abstract)
                     .Case(KeywordModifierSet::Base, SemIR::Class::Base)
                     .Default(SemIR::Class::Final);

  auto decl_block_id = context.inst_block_stack().Pop();

  // Add the class declaration.
  auto class_decl = SemIR::ClassDecl{.type_id = SemIR::TypeType::TypeId,
                                     .class_id = SemIR::ClassId::None,
                                     .decl_block_id = decl_block_id};
  auto class_decl_id = AddPlaceholderInst(context, node_id, class_decl);

  // TODO: Store state regarding is_extern.
  SemIR::Class class_info = {
      name_context.MakeEntityWithParamsBase(name, class_decl_id, is_extern,
                                            SemIR::LibraryNameId::None),
      {// `.self_type_id` depends on the ClassType, so is set below.
       .self_type_id = SemIR::TypeId::None,
       .inheritance_kind = inheritance_kind,
       .is_union = is_union}};

  DiagnoseIfGenericMissingExplicitParameters(context, class_info);

  // Merge into a previous declaration through `TryMergeRedecl`; the
  // `class`/`union` flip check and the `union` diagnostic spelling live inside
  // the template, keyed on `class_info.is_union`.
  SemIR::ScopeLookupResult lookup_result =
      context.decl_name_stack().LookupOrAddName(
          name_context, class_decl_id, introducer.modifier_set.GetAccessKind());
  TryMergeRedecl(context, name_context, lookup_result,
                 MergeRedeclEntityInfo<SemIR::Class>{
                     .new_entity_decl = class_decl, .new_entity = class_info},
                 is_definition);

  // Create a new class if this isn't a valid redeclaration.
  bool is_new_class = !class_decl.class_id.has_value();
  if (is_new_class) {
    // TODO: If this is an invalid redeclaration of a non-class entity or there
    // was an error in the qualifier, we will have lost track of the class name
    // here. We should keep track of it even if the name is invalid.
    class_info.generic_id = BuildGenericDecl(context, class_decl_id);
    class_decl.class_id = context.classes().Add(class_info);
    if (class_info.has_parameters()) {
      class_decl.type_id = GetParameterizedClassType(
          context, class_decl.class_id, context.scope_stack().PeekSpecificId());
    }
  } else {
    auto prev_decl_generic_id =
        context.classes().Get(class_decl.class_id).generic_id;
    FinishGenericRedecl(context, prev_decl_generic_id);
  }

  // Write the class ID into the ClassDecl.
  ReplaceInstBeforeConstantUse(context, class_decl_id, class_decl);

  if (is_new_class) {
    // TODO: Form this as part of building the definition, not as part of the
    // declaration.
    SetClassSelfType(context, class_decl.class_id);
  }

  if (!is_definition && context.sem_ir().is_impl() && !is_extern) {
    context.definitions_required_by_decl().push_back(class_decl_id);
  }

  return {class_decl.class_id, class_decl_id};
}

auto SetClassSelfType(Context& context, SemIR::ClassId class_id) -> void {
  auto& class_info = context.classes().Get(class_id);
  auto specific_id = context.generics().GetSelfSpecific(class_info.generic_id);
  class_info.self_type_id = GetClassType(context, class_id, specific_id);
}

auto StartClassDefinition(Context& context, SemIR::Class& class_info,
                          SemIR::InstId definition_id) -> void {
  // Track that this declaration is the definition.
  CARBON_CHECK(!class_info.has_definition_started());
  class_info.definition_id = definition_id;
  class_info.scope_id = context.name_scopes().Add(
      definition_id, SemIR::NameId::None, class_info.parent_scope_id);

  // Introduce `Self`.
  auto self_type_inst_id =
      context.types().GetTypeInstId(class_info.self_type_id);
  context.name_scopes().AddRequiredName(
      class_info.scope_id, SemIR::NameId::SelfType, self_type_inst_id);
  context.name_scopes()
      .Get(class_info.scope_id)
      .set_self_type_id(self_type_inst_id);
}

// Checks that the specified finished adapter definition is valid and builds and
// returns a corresponding complete type witness instruction.
static auto CheckCompleteAdapterClassType(
    Context& context, Parse::NodeId node_id, SemIR::ClassId class_id,
    llvm::ArrayRef<SemIR::InstId> field_decls,
    llvm::ArrayRef<SemIR::InstId> body) -> SemIR::InstId {
  const auto& class_info = context.classes().Get(class_id);
  if (class_info.base_id.has_value()) {
    CARBON_DIAGNOSTIC(AdaptWithBase, Error, "adapter with base class");
    CARBON_DIAGNOSTIC_LABEL(AdaptWithBaseHere, "`base` declaration is here");
    context.emitter()
        .Build(class_info.adapt_id, AdaptWithBase)
        .Attach(class_info.base_id, AdaptWithBaseHere)
        .Emit();
    return SemIR::ErrorInst::InstId;
  }

  if (!field_decls.empty()) {
    CARBON_DIAGNOSTIC(AdaptWithFields, Error, "adapter with fields");
    CARBON_DIAGNOSTIC_LABEL(AdaptWithFieldHere,
                            "first field declaration is here");
    context.emitter()
        .Build(class_info.adapt_id, AdaptWithFields)
        .Attach(field_decls.front(), AdaptWithFieldHere)
        .Emit();
    return SemIR::ErrorInst::InstId;
  }

  for (auto inst_id : body) {
    if (auto function_decl =
            context.insts().TryGetAs<SemIR::FunctionDecl>(inst_id)) {
      auto& function = context.functions().Get(function_decl->function_id);
      if (function.virtual_modifier ==
          SemIR::Function::VirtualModifier::Virtual) {
        CARBON_DIAGNOSTIC(AdaptWithVirtual, Error,
                          "adapter with virtual function");
        CARBON_DIAGNOSTIC_LABEL(AdaptWithVirtualHere,
                                "first virtual function declaration is here");
        context.emitter()
            .Build(class_info.adapt_id, AdaptWithVirtual)
            .Attach(inst_id, AdaptWithVirtualHere)
            .Emit();
        return SemIR::ErrorInst::InstId;
      }
    }
  }

  // The object representation of the adapter is the object representation
  // of the adapted type.
  auto adapted_type_id =
      class_info.GetAdaptedType(context.sem_ir(), SemIR::SpecificId::None);
  auto object_repr_id = context.types().GetObjectRepr(adapted_type_id);

  return AddInst<SemIR::CompleteTypeWitness>(
      context, node_id,
      {.type_id = GetSingletonType(context, SemIR::WitnessType::TypeInstId),
       // TODO: Use InstId from the adapt declaration.
       .object_repr_type_inst_id =
           context.types().GetTypeInstId(object_repr_id)});
}

static auto AddStructTypeFields(
    Context& context,
    llvm::SmallVector<SemIR::StructTypeField>& struct_type_fields,
    llvm::ArrayRef<SemIR::InstId> field_decls) -> SemIR::StructTypeFieldsId {
  for (auto field_decl_id : field_decls) {
    auto field_decl = context.insts().GetAs<SemIR::FieldDecl>(field_decl_id);
    auto& field = context.fields().Get(field_decl.field_id);
    field.index =
        SemIR::ElementIndex{static_cast<int>(struct_type_fields.size())};
    if (field_decl.type_id == SemIR::ErrorInst::TypeId) {
      struct_type_fields.push_back(
          {.name_id = field.name_id,
           .type_inst_id = SemIR::ErrorInst::TypeInstId});
      continue;
    }
    auto unbound_element_type =
        context.sem_ir().types().GetAs<SemIR::UnboundElementType>(
            field_decl.type_id);
    struct_type_fields.push_back(
        {.name_id = field.name_id,
         .type_inst_id = unbound_element_type.element_type_inst_id});
  }
  auto fields_id =
      context.struct_type_fields().AddCanonical(struct_type_fields);
  return fields_id;
}

// Result of comparing a virtual function in a base class with a potential
// overrider in a derived class.
enum class OverrideMatchResult : uint8_t {
  // The functions match.
  Match,
  // The potential overrider is not marked `override`.
  NotAnOverride,
  // The names do not match.
  NameMismatch,
  // The arity (number of explicit parameters) does not match.
  ArityMismatch,
};

// Compares a virtual function in a base class with a potential overrider in a
// derived class.
static auto CompareVirtualWithOverrider(const SemIR::Function& base_fn,
                                        const SemIR::Function& derived_fn)
    -> OverrideMatchResult {
  if (derived_fn.virtual_modifier !=
      SemIR::FunctionFields::VirtualModifier::Override) {
    return OverrideMatchResult::NotAnOverride;
  }
  if (derived_fn.name_id != base_fn.name_id) {
    return OverrideMatchResult::NameMismatch;
  }
  if (derived_fn.call_param_ranges.explicit_size() !=
      base_fn.call_param_ranges.explicit_size()) {
    return OverrideMatchResult::ArityMismatch;
  }
  // TODO: We should check more thoroughly for compatibility between the two
  // functions here, so that we can determine which function is being overridden
  // if the base function is in a C++ overload set.
  return OverrideMatchResult::Match;
}

// Returns whether an override can get its object from the caller of a function,
// and diagnoses one of a function that takes `var self`. For that, the caller
// makes the copy, and it only knows the class that declares the function. So
// the override would get a part of its object, whose vtable names the function
// of the base class.
// TODO: Pass the object, and make the copy in the function that the vtable
// names.
static auto CheckSelfOfOverridden(Context& context, SemIR::InstId override_id,
                                  SemIR::FunctionId base_fn_id) -> bool {
  const auto& base_fn = context.functions().Get(base_fn_id);
  auto self_id = FindSelfPattern(context, base_fn.param_patterns_id);
  if (!self_id.has_value()) {
    return true;
  }
  auto self_const_id = context.constant_values().GetConstantInstId(self_id);
  if (self_const_id == SemIR::ErrorInst::InstId) {
    // Diagnosed at the function, such as `var self` in an abstract class.
    return false;
  }
  if (!self_const_id.has_value() ||
      !context.insts().Is<SemIR::VarParamPattern>(self_const_id)) {
    return true;
  }
  CARBON_DIAGNOSTIC(OverrideOfVarSelf, Error,
                    "overriding a function that takes `var self` is not "
                    "supported");
  CARBON_DIAGNOSTIC_LABEL(OverrideOfVarSelfHere,
                          "take `self` or `ref self` here; the override can "
                          "still take `var self`");
  context.emitter()
      .Build(SemIR::LocId(override_id), OverrideOfVarSelf)
      .Attach(base_fn.first_owning_decl_id, OverrideOfVarSelfHere)
      .Emit();
  return false;
}

// Returns whether the class declares a function with the given name that was
// diagnosed, or will be: an `override fn` that overrides nothing, which is not
// in `implemented_impls`, or a function whose return type is an error.
static auto DeclaresInvalidOverride(
    Context& context, const SemIR::Class& class_info, SemIR::NameId name_id,
    const Set<SemIR::FunctionId, 16>& implemented_impls) -> bool {
  const auto& scope = context.name_scopes().Get(class_info.scope_id);
  auto entry_id = scope.Lookup(name_id);
  if (!entry_id || !scope.GetEntry(*entry_id).result.is_found()) {
    return false;
  }
  auto fn_decl = context.insts().TryGetAs<SemIR::FunctionDecl>(
      scope.GetEntry(*entry_id).result.target_inst_id());
  if (!fn_decl || implemented_impls.Contains(fn_decl->function_id)) {
    return false;
  }
  const auto& fn = context.functions().Get(fn_decl->function_id);
  return fn.virtual_modifier == SemIR::Function::VirtualModifier::Override ||
         fn.return_type_inst_id == SemIR::ErrorInst::TypeInstId;
}

// Diagnoses the given `abstract` functions, which the class inherits and leaves
// unimplemented although it is not `abstract`.
static auto DiagnoseUnimplementedAbstractFunctions(
    Context& context, const SemIR::Class& class_info,
    llvm::ArrayRef<SemIR::FunctionId> abstract_fn_ids) -> void {
  CARBON_DIAGNOSTIC(
      UnimplementedAbstractFunction, Error,
      "class `{0}` is not `abstract`, but does not override "
      "{1:=1:an `abstract` function|:`abstract` functions} of its base class",
      SemIR::NameId, Diagnostics::IntAsSelect);
  CARBON_DIAGNOSTIC_LABEL(UnimplementedAbstractFunctionHere,
                          "`abstract` function `{0}` declared here",
                          SemIR::NameId);
  auto builder = context.emitter().Build(
      class_info.definition_id, UnimplementedAbstractFunction,
      class_info.name_id, static_cast<int>(abstract_fn_ids.size()));
  for (auto fn_id : abstract_fn_ids) {
    const auto& fn = context.functions().Get(fn_id);
    builder.Attach(fn.first_owning_decl_id, UnimplementedAbstractFunctionHere,
                   fn.name_id);
  }
  builder.Emit();
}

auto LoadClassVtable(Context& context, const SemIR::Class& class_info,
                     SemIR::SpecificId specific_id) -> SemIR::VtableId {
  auto id = class_info.vtable_decl_id;
  if (!id.has_value()) {
    return SemIR::VtableId::None;
  }
  LoadImportRef(context, id);
  auto constant =
      specific_id.has_value()
          ? SemIR::GetConstantValueInSpecific(context.sem_ir(), specific_id, id)
          : context.constant_values().GetAttached(id);
  if (!constant.has_value() || !constant.is_constant() ||
      constant == SemIR::ErrorInst::ConstantId) {
    return SemIR::VtableId::None;
  }
  auto vtable_id = context.constant_values()
                       .GetInstAs<SemIR::VtableDecl>(constant)
                       .vtable_id;
  const auto& vtable = context.vtables().Get(vtable_id);
  for (auto& fn_id :
       context.inst_blocks().GetMutable(vtable.virtual_functions_id)) {
    if (!fn_id.has_value()) {
      continue;
    }
    LoadImportRef(context, fn_id);
    // As in `BuildClassDefinition`, a foreign method that failed to import was
    // already diagnosed. Leave its slot empty to preserve later indices.
    if (!vtable.carbon_native_vtable &&
        context.constant_values().Get(fn_id) == SemIR::ErrorInst::ConstantId) {
      fn_id = SemIR::InstId::None;
    }
  }
  for (auto fn_id :
       context.inst_blocks().GetOrEmpty(vtable.carbon_introducers_id)) {
    if (fn_id.has_value()) {
      LoadImportRef(context, fn_id);
    }
  }
  return vtable_id;
}

// A symbolic specific must belong to the derived class's generic so it can
// be specialized again in a further derived class or in lowering. This applies
// to both the current implementation and the original declaration of a slot.
static auto InheritVtableEntry(Context& context,
                               Parse::ClassDefinitionId node_id,
                               const SemIR::DecomposedVirtualFunction& entry)
    -> SemIR::InstId {
  if (entry.fn_decl_const_id.is_symbolic()) {
    if (auto fn = context.insts().TryGetAs<SemIR::SpecificFunction>(
            entry.fn_decl_id)) {
      return GetOrAddInst<SemIR::SpecificFunction>(
          context, node_id,
          {.type_id = GetSingletonType(context,
                                       SemIR::SpecificFunctionType::TypeInstId),
           .callee_id = fn->callee_id,
           .specific_id = fn->specific_id});
    }
  }
  return entry.fn_decl_id;
}

// Builds and returns a vtable for the current class, along with a bool
// indicating whether it is a Carbon-native vtable (false for a foreign vtable
// inherited from a C++ base class). Assumes that the virtual functions for the
// class are listed as the top element of the `vtable_stack`.
static auto BuildVtable(Context& context, Parse::ClassDefinitionId node_id,
                        SemIR::ClassId class_id,
                        std::optional<SemIR::ClassType> base_class_type,
                        llvm::ArrayRef<SemIR::InstId> vtable_contents)
    -> std::pair<SemIR::VtableId, bool> {
  auto base_vtable_id = SemIR::VtableId::None;
  auto base_class_specific_id = SemIR::SpecificId::None;
  bool base_is_abstract = false;

  // Get some base class/type/specific info.
  if (base_class_type) {
    auto& base_class_info = context.classes().Get(base_class_type->class_id);
    base_is_abstract = base_class_info.inheritance_kind ==
                       SemIR::Class::InheritanceKind::Abstract;
    base_vtable_id = LoadClassVtable(context, base_class_info);
    base_class_specific_id = base_class_type->specific_id;
  }

  const auto& class_info = context.classes().Get(class_id);
  auto class_generic_id = class_info.generic_id;

  // Wrap vtable entries in SpecificFunctions as needed/in generic classes.
  auto build_specific_function =
      [&](SemIR::InstId fn_decl_id) -> SemIR::InstId {
    if (!class_generic_id.has_value()) {
      return fn_decl_id;
    }
    const auto& fn_decl =
        context.insts().GetAs<SemIR::FunctionDecl>(fn_decl_id);
    const auto& function = context.functions().Get(fn_decl.function_id);
    return GetOrAddInst<SemIR::SpecificFunction>(
        context, node_id,
        {.type_id =
             GetSingletonType(context, SemIR::SpecificFunctionType::TypeInstId),
         .callee_id = fn_decl_id,
         .specific_id =
             context.generics().GetSelfSpecific(function.generic_id)});
  };

  llvm::SmallVector<SemIR::InstId> vtable;
  llvm::SmallVector<SemIR::InstId> carbon_introducers;
  Set<SemIR::FunctionId, 16> implemented_impls;
  llvm::SmallVector<SemIR::FunctionId> unimplemented_fn_ids;
  bool carbon_native_vtable = true;

  // Add vtable entries from the base class, updating them to point to a derived
  // class overrider if there is one.
  if (base_vtable_id.has_value()) {
    const auto& base_vtable = context.vtables().Get(base_vtable_id);
    carbon_native_vtable = base_vtable.carbon_native_vtable;
    auto base_vtable_inst_block =
        context.inst_blocks().Get(base_vtable.virtual_functions_id);
    vtable.resize(base_vtable_inst_block.size(), SemIR::InstId::None);
    auto base_introducers =
        context.inst_blocks().GetOrEmpty(base_vtable.carbon_introducers_id);
    CARBON_CHECK(base_introducers.empty() ||
                 base_introducers.size() == base_vtable_inst_block.size());
    // A new override changes the implementation but keeps the declaration
    // and specific that introduced the slot.
    for (auto id : base_introducers) {
      if (id.has_value()) {
        auto introducer = DecomposeVirtualFunction(context.sem_ir(), id,
                                                   base_class_specific_id);
        if (introducer.specific_id.has_value()) {
          id = InheritVtableEntry(context, node_id, introducer);
        } else {
          id = context.functions().Get(introducer.function_id).first_decl_id();
        }
      }
      carbon_introducers.push_back(id);
    }

    // TODO: Avoid quadratic search. Perhaps build a map from `NameId` to the
    // elements of the top of `vtable_stack`.
    for (auto [base_slot, base_vtable_entry_id] :
         llvm::enumerate(base_vtable_inst_block)) {
      if (!base_vtable_entry_id.has_value()) {
        // Only actual functions participate in override matching.
        CARBON_CHECK(!carbon_native_vtable);
        continue;
      }

      auto entry = DecomposeVirtualFunction(
          context.sem_ir(), base_vtable_entry_id, base_class_specific_id);
      auto fn_id = entry.function_id;
      const auto& fn = context.sem_ir().functions().Get(fn_id);
      const auto* i = llvm::find_if(
          vtable_contents, [&](SemIR::InstId override_fn_decl_id) -> bool {
            const auto& override_fn = context.functions().Get(
                context.insts()
                    .GetAs<SemIR::FunctionDecl>(override_fn_decl_id)
                    .function_id);
            return CompareVirtualWithOverrider(fn, override_fn) ==
                   OverrideMatchResult::Match;
          });
      if (i == vtable_contents.end() &&
          fn.virtual_modifier == SemIR::Function::VirtualModifier::Abstract) {
        // If a class between declares the function again, that adds an entry.
        // One `override fn` implements both, so only the last one is missing.
        llvm::erase_if(unimplemented_fn_ids, [&](SemIR::FunctionId other_id) {
          const auto& other = context.functions().Get(other_id);
          return other.name_id == fn.name_id &&
                 other.parent_scope_id != fn.parent_scope_id &&
                 other.call_param_ranges.explicit_size() ==
                     fn.call_param_ranges.explicit_size();
        });
        unimplemented_fn_ids.push_back(fn_id);
      }
      if (i != vtable_contents.end()) {
        auto override_fn_id =
            context.insts().GetAs<SemIR::FunctionDecl>(*i).function_id;
        implemented_impls.Insert(override_fn_id);

        // TODO: When the base class is a C++ class, we could have multiple
        // potential functions to override. Check against each of them rather
        // than trying to override them all.
        auto slot = base_slot;
        // A C++ override of a Carbon introduction occupies its visible
        // slot. A Carbon override goes back into the paired Carbon slot.
        if (!carbon_native_vtable && slot + 1 < base_introducers.size() &&
            base_introducers[slot + 1].has_value()) {
          ++slot;
        }
        auto signature = entry;
        if (!base_introducers.empty() && base_introducers[slot].has_value()) {
          signature = DecomposeVirtualFunction(
              context.sem_ir(), base_introducers[slot], base_class_specific_id);
        } else if (carbon_native_vtable) {
          // A single method can override more than one declaration. A later
          // override needs the original signature of each of those slots.
          carbon_introducers.resize(vtable.size(), SemIR::InstId::None);
          carbon_introducers[slot] =
              entry.specific_id.has_value()
                  ? InheritVtableEntry(context, node_id, entry)
                  : fn.first_decl_id();
        }
        auto override_or_thunk_id =
            CheckSelfOfOverridden(context, *i, signature.function_id)
                ? BuildThunk(context, signature.function_id,
                             signature.specific_id, class_info.self_type_id, *i,
                             /*defer_definition=*/true)
                : SemIR::ErrorInst::InstId;
        if (override_or_thunk_id != SemIR::ErrorInst::InstId) {
          auto override_or_thunk_fn_id =
              context.insts()
                  .GetAs<SemIR::FunctionDecl>(override_or_thunk_id)
                  .function_id;
          auto& override_or_thunk_fn =
              context.functions().Get(override_or_thunk_fn_id);
          override_or_thunk_fn.virtual_index = slot;
          const auto& signature_fn =
              context.functions().Get(signature.function_id);
          CARBON_CHECK(override_or_thunk_fn.virtual_index ==
                       signature_fn.virtual_index);
          vtable[slot] = build_specific_function(override_or_thunk_id);
          continue;
        }
      }
      vtable[base_slot] = InheritVtableEntry(context, node_id, entry);
    }
  }
  llvm::erase_if(unimplemented_fn_ids, [&](SemIR::FunctionId fn_id) {
    return DeclaresInvalidOverride(context, class_info,
                                   context.functions().Get(fn_id).name_id,
                                   implemented_impls);
  });

  // Only an abstract class can leave an `abstract` function unimplemented. If
  // the base class is not abstract either, it was diagnosed there.
  if (!unimplemented_fn_ids.empty() && base_is_abstract &&
      class_info.inheritance_kind != SemIR::Class::InheritanceKind::Abstract) {
    DiagnoseUnimplementedAbstractFunctions(context, class_info,
                                           unimplemented_fn_ids);
  }

  // Add any remaining virtual functions from the derived class to the vtable,
  // and diagnose any `override fn`s that didn't override anything.
  for (auto inst_id : vtable_contents) {
    auto fn_decl = context.insts().GetAs<SemIR::FunctionDecl>(inst_id);
    auto& fn = context.functions().Get(fn_decl.function_id);
    if (fn.virtual_modifier !=
        SemIR::FunctionFields::VirtualModifier::Override) {
      bool paired = !carbon_native_vtable && !class_generic_id.has_value() &&
                    NeedsCarbonVirtualResultEntry(context, fn_decl.function_id);
      if (paired) {
        // Reserve the C++ entry immediately before the Carbon entry.
        vtable.push_back(SemIR::InstId::None);
        carbon_introducers.resize(vtable.size(), SemIR::InstId::None);
      }
      fn.virtual_index = vtable.size();
      vtable.push_back(build_specific_function(inst_id));
      if (paired) {
        carbon_introducers.push_back(vtable.back());
      }
    } else if (!implemented_impls.Lookup(fn_decl.function_id)) {
      CARBON_DIAGNOSTIC(OverrideWithoutVirtualInBase, Error,
                        "override without compatible virtual in base class");
      CARBON_DIAGNOSTIC_LABEL(
          OverrideCandidateArityMismatch,
          "base class function has {2:more|fewer} parameters "
          "({0} vs {1} excluding `self`)",
          Diagnostics::IntAsSelect, Diagnostics::IntAsSelect,
          Diagnostics::BoolAsSelect);
      auto builder = context.emitter().Build(SemIR::LocId(inst_id),
                                             OverrideWithoutVirtualInBase);
      if (base_vtable_id.has_value()) {
        const auto& base_vtable = context.vtables().Get(base_vtable_id);
        auto base_vtable_inst_block =
            context.inst_blocks().Get(base_vtable.virtual_functions_id);
        for (auto base_vtable_entry_id : base_vtable_inst_block) {
          if (!base_vtable_entry_id.has_value()) {
            continue;
          }
          auto [derived_vtable_entry_id, derived_vtable_entry_const_id, fn_id,
                specific_id] =
              DecomposeVirtualFunction(context.sem_ir(), base_vtable_entry_id,
                                       base_class_specific_id);
          const auto& base_fn = context.sem_ir().functions().Get(fn_id);
          switch (CompareVirtualWithOverrider(base_fn, fn)) {
            case OverrideMatchResult::ArityMismatch:
              builder.Attach(base_fn.first_owning_decl_id,
                             OverrideCandidateArityMismatch,
                             base_fn.call_param_ranges.explicit_size() - 1,
                             fn.call_param_ranges.explicit_size() - 1,
                             base_fn.call_param_ranges.explicit_size() >
                                 fn.call_param_ranges.explicit_size());
              break;
            case OverrideMatchResult::NameMismatch:
              // TODO: If the name is similar enough and the overrider otherwise
              // matches, emit a note about the potential misspelling.
              break;
            case OverrideMatchResult::Match:
              CARBON_FATAL("Unexpectedly found a matching overrider");
            case OverrideMatchResult::NotAnOverride:
              CARBON_FATAL("Should only consider `override fn`s here");
          }
        }
      }
      builder.Emit();
    }
  }

  if (!carbon_introducers.empty()) {
    carbon_introducers.resize(vtable.size(), SemIR::InstId::None);
  }
  auto vtable_id = context.vtables().Add(
      {{.class_id = class_id,
        .virtual_functions_id = context.inst_blocks().Add(vtable),
        .carbon_introducers_id =
            carbon_introducers.empty()
                ? SemIR::InstBlockId::None
                : context.inst_blocks().Add(carbon_introducers),
        .carbon_native_vtable = carbon_native_vtable}});
  return {vtable_id, carbon_native_vtable};
}

// Checks that the specified finished class definition is valid and builds and
// returns a corresponding complete type witness instruction.
static auto CheckCompleteClassType(
    Context& context, Parse::ClassDefinitionId node_id, SemIR::ClassId class_id,
    llvm::ArrayRef<SemIR::InstId> field_decls,
    llvm::ArrayRef<SemIR::InstId> vtable_contents,
    llvm::ArrayRef<SemIR::InstId> body) -> SemIR::InstId {
  auto& class_info = context.classes().Get(class_id);
  if (class_info.adapt_id.has_value()) {
    return CheckCompleteAdapterClassType(context, node_id, class_id,
                                         field_decls, body);
  }

  bool defining_vptr = class_info.is_dynamic;
  auto base_type_id =
      class_info.GetBaseType(context.sem_ir(), SemIR::SpecificId::None);
  // TODO: Use InstId from base declaration.
  auto base_type_inst_id = context.types().GetTypeInstId(base_type_id);
  std::optional<SemIR::ClassType> base_class_type;
  if (base_type_id.has_value()) {
    // TODO: If the base class is template dependent, we will need to decide
    // whether to add a vptr as part of instantiation.
    base_class_type = context.types().TryGetAs<SemIR::ClassType>(base_type_id);
    if (base_class_type &&
        context.classes().Get(base_class_type->class_id).is_dynamic) {
      defining_vptr = false;
    }
  }

  llvm::SmallVector<SemIR::StructTypeField> struct_type_fields;
  struct_type_fields.reserve(defining_vptr + class_info.base_id.has_value() +
                             field_decls.size());
  if (defining_vptr) {
    struct_type_fields.push_back(
        {.name_id = SemIR::NameId::Vptr,
         .type_inst_id = context.types().GetTypeInstId(
             GetPointerType(context, SemIR::VtableType::TypeInstId))});
  }
  if (base_type_id.has_value()) {
    auto base_decl = context.insts().GetAs<SemIR::BaseDecl>(class_info.base_id);
    base_decl.index =
        SemIR::ElementIndex{static_cast<int>(struct_type_fields.size())};
    ReplaceInstPreservingConstantValue(context, class_info.base_id, base_decl);
    struct_type_fields.push_back(
        {.name_id = SemIR::NameId::Base, .type_inst_id = base_type_inst_id});
  }

  bool foreign_vtable = false;
  if (class_info.is_dynamic) {
    auto [vtable_id, carbon_native_vtable] = BuildVtable(
        context, node_id, class_id, base_class_type, vtable_contents);
    foreign_vtable = !carbon_native_vtable;
    auto vptr_type_id = GetPointerType(context, SemIR::VtableType::TypeInstId);
    class_info.vtable_decl_id = AddInst<SemIR::VtableDecl>(
        context, node_id, {.type_id = vptr_type_id, .vtable_id = vtable_id});
  }

  auto struct_type_id = GetStructType(
      context, AddStructTypeFields(context, struct_type_fields, field_decls));

  auto complete_type_witness_id = AddInst<SemIR::CompleteTypeWitness>(
      context, node_id,
      {.type_id = GetSingletonType(context, SemIR::WitnessType::TypeInstId),
       .object_repr_type_inst_id =
           context.types().GetTypeInstId(struct_type_id)});
  class_info.complete_type_witness_id = complete_type_witness_id;

  if (foreign_vtable && !class_info.generic_id.has_value()) {
    ExportAndCompleteClassToCpp(
        context,
        context.types().GetAs<SemIR::ClassType>(class_info.self_type_id));
  }

  return complete_type_witness_id;
}

auto ComputeClassObjectRepr(Context& context, Parse::ClassDefinitionId node_id,
                            SemIR::ClassId class_id,
                            llvm::ArrayRef<SemIR::InstId> field_decls,
                            llvm::ArrayRef<SemIR::InstId> vtable_contents,
                            llvm::ArrayRef<SemIR::InstId> body) -> void {
  auto complete_type_witness_id = CheckCompleteClassType(
      context, node_id, class_id, field_decls, vtable_contents, body);
  auto& class_info = context.classes().Get(class_id);
  class_info.complete_type_witness_id = complete_type_witness_id;
}

// Checks that the specified finished union definition is valid and builds and
// returns a corresponding complete type witness instruction, or the error
// witness after diagnosing.
static auto CheckCompleteUnionType(
    Context& context, Parse::UnionDefinitionId node_id, SemIR::ClassId class_id,
    llvm::ArrayRef<SemIR::InstId> field_decls,
    llvm::ArrayRef<SemIR::InstId> vtable_contents) -> SemIR::InstId {
  // Copied out: the class store is not held across the field walks below.
  const auto class_info = context.classes().Get(class_id);
  CARBON_CHECK(class_info.is_union);
  // The parser admits neither `adapt` nor `base` in a union body, and
  // `virtual` is stripped from every method of a final class before it could
  // reach the vtable.
  CARBON_CHECK(!class_info.adapt_id.has_value() &&
               !class_info.base_id.has_value() && vtable_contents.empty());

  // This also assigns each field's element index, which `ClassElementAccess`
  // and the lowered byte-offset access index by; it runs before any early
  // return below so that no field is left with a `None` element index, even
  // in a union that completes with the error witness.
  llvm::SmallVector<SemIR::StructTypeField> struct_type_fields;
  struct_type_fields.reserve(field_decls.size());
  auto fields_id =
      AddStructTypeFields(context, struct_type_fields, field_decls);

  // TODO: A union with its own parameters or inside a generic scope can
  // have dependent fields. The checks below require concrete layouts and
  // decide at the definition whether each field has trivial operations.
  // Supporting generic unions also requires checking those properties for
  // each specific, separately from computing its layout (docs/design/unions.md,
  // "Declaring a union").
  if (class_info.generic_id.has_value()) {
    context.TODO(class_info.definition_id, "generic union");
    return SemIR::ErrorInst::InstId;
  }

  if (field_decls.empty()) {
    CARBON_DIAGNOSTIC(UnionWithoutFields, Error,
                      "union `{0}` must declare at least one field",
                      SemIR::NameId);
    context.emitter().Emit(class_info.definition_id, UnionWithoutFields,
                           class_info.name_id);
    return SemIR::ErrorInst::InstId;
  }

  // Every field must be trivially destructible and trivially copyable
  // (docs/design/unions.md, "Field rules in 0.1"). For the copy check, impl
  // lookup for each class type in the field decides whether its `Core.Copy`
  // impl is declared outside package `Core`. Report all offending fields.
  bool has_error = false;
  auto size = SemIR::ObjectSize::Zero();
  auto align = SemIR::ObjectSize::Bytes(1);
  for (auto [i, field] : llvm::enumerate(struct_type_fields)) {
    if (field.type_inst_id == SemIR::ErrorInst::TypeInstId) {
      // Already diagnosed at the field declaration.
      has_error = true;
      continue;
    }
    auto field_type_id =
        context.types().GetTypeIdForTypeInstId(field.type_inst_id);
    if (!IsTriviallyDestructible(context, SemIR::LocId(field_decls[i]),
                                 field_type_id) ||
        HasNonTrivialUserCopyImpl(context, SemIR::LocId(field_decls[i]),
                                  field_type_id)) {
      CARBON_DIAGNOSTIC(UnionFieldNotTriviallyCopyable, Error,
                        "union field `{0}` has type {1}, which is not "
                        "trivially copyable and destructible",
                        SemIR::NameId, InstIdAsType);
      context.emitter().Emit(field_decls[i], UnionFieldNotTriviallyCopyable,
                             field.name_id, field.type_inst_id);
      has_error = true;
      continue;
    }
    // Fields are complete at their declaration and the union is concrete, so
    // every field has a concrete layout.
    auto layout =
        context.types().GetCompleteTypeInfo(field_type_id).object_layout;
    CARBON_CHECK(layout.has_value(), "Dependent layout for union field {0}",
                 context.types().GetAsInst(field_type_id));
    size = std::max(size, layout.size);
    align = std::max(align, layout.alignment);
  }
  if (has_error) {
    return SemIR::ErrorInst::InstId;
  }

  // The layout rule, literally: every field at offset 0, `align(U)` the
  // maximum field alignment, `size(U)` the maximum field size rounded up to
  // `align(U)` (docs/design/unions.md, "Layout").
  llvm::SmallVector<SemIR::ObjectSize> layout;
  static_assert(SemIR::CustomLayoutId::SizeIndex == 0);
  layout.push_back(size.AlignedTo(align));
  static_assert(SemIR::CustomLayoutId::AlignIndex == 1);
  layout.push_back(align);
  static_assert(SemIR::CustomLayoutId::FirstFieldIndex == 2);
  layout.append(struct_type_fields.size(), SemIR::ObjectSize::Zero());

  auto object_repr_type_inst_id = AddTypeInst(
      context, node_id,
      SemIR::CustomLayoutType{
          .type_id = SemIR::TypeType::TypeId,
          .fields_id = fields_id,
          .layout_id = context.custom_layouts().AddCanonical(layout)});
  return AddInst<SemIR::CompleteTypeWitness>(
      context, node_id,
      {.type_id = GetSingletonType(context, SemIR::WitnessType::TypeInstId),
       .object_repr_type_inst_id = object_repr_type_inst_id});
}

auto ComputeUnionObjectRepr(Context& context, Parse::UnionDefinitionId node_id,
                            SemIR::ClassId class_id,
                            llvm::ArrayRef<SemIR::InstId> field_decls,
                            llvm::ArrayRef<SemIR::InstId> vtable_contents)
    -> void {
  auto complete_type_witness_id = CheckCompleteUnionType(
      context, node_id, class_id, field_decls, vtable_contents);
  auto& class_info = context.classes().Get(class_id);
  class_info.complete_type_witness_id = complete_type_witness_id;
}

auto InNonStaticFieldDecl(Context& context) -> bool {
  return context.full_pattern_stack().CurrentKindIs(
             FullPatternStack::Kind::ClassScopeVarDecl) &&
         !context.decl_introducer_state_stack()
              .innermost()
              .modifier_set.HasAnyOf(KeywordModifierSet::Static);
}

auto InStaticClassScopeVar(Context& context) -> bool {
  return context.full_pattern_stack().CurrentKindIs(
             FullPatternStack::Kind::ClassScopeVarDecl) &&
         context.decl_introducer_state_stack()
             .innermost()
             .modifier_set.HasAnyOf(KeywordModifierSet::Static);
}

auto InClassScopeLet(Context& context) -> bool {
  return context.full_pattern_stack().CurrentKindIs(
      FullPatternStack::Kind::ClassScopeLetDecl);
}

auto LookupClassFieldByStructField(Context& context,
                                   const SemIR::NameScope& class_scope,
                                   const SemIR::StructTypeField& struct_field)
    -> std::optional<SemIR::InstStore::GetAsWithIdResult<SemIR::FieldDecl>> {
  auto entry_id = class_scope.Lookup(struct_field.name_id);
  if (!entry_id) {
    return std::nullopt;
  }
  auto entry_inst_id = class_scope.GetEntry(*entry_id).result.target_inst_id();
  LoadImportRef(context, entry_inst_id);
  return SemIR::GetClassFieldFromScopeEntry(context.sem_ir(), entry_inst_id);
}

}  // namespace Carbon::Check
