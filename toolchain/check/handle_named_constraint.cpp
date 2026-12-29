// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <optional>

#include "toolchain/check/context.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/handle.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/interface.h"
#include "toolchain/check/merge.h"
#include "toolchain/check/modifiers.h"
#include "toolchain/check/pattern.h"
#include "toolchain/check/type.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/named_constraint.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

auto HandleParseNode(Context& context,
                     Parse::NamedConstraintIntroducerId node_id) -> bool {
  // This named constraint is potentially generic.
  StartGenericDecl(context);
  // Create an instruction block to hold the instructions created as part of the
  // named constraint signature, such as generic parameters.
  context.inst_block_stack().Push();
  // Optional modifiers and the name follow.
  context.decl_introducer_state_stack().Push<Lex::TokenKind::Constraint>();
  context.decl_name_stack().PushScopeAndStartName();

  // Push the bracketing node.
  context.node_stack().Push(node_id);
  return true;
}

static auto BuildNamedConstraintDecl(Context& context,
                                     Parse::AnyNamedConstraintDeclId node_id,
                                     bool is_definition)
    -> std::tuple<SemIR::NamedConstraintId, SemIR::InstId> {
  auto name = PopNameComponent(context);
  auto name_context = context.decl_name_stack().FinishName(name);
  context.node_stack()
      .PopAndDiscardSoloNodeId<Parse::NodeKind::NamedConstraintIntroducer>();

  // Process modifiers. `template` marks a template constraint.
  auto [_, parent_scope_inst] =
      context.name_scopes().GetInstIfValid(name_context.parent_scope_id);
  auto introducer =
      context.decl_introducer_state_stack().Pop<Lex::TokenKind::Constraint>();
  CheckAccessModifiersOnDecl(context, introducer, parent_scope_inst);
  LimitModifiersOnDecl(
      context, introducer,
      KeywordModifierSet::Access | KeywordModifierSet::Template);
  bool is_template =
      introducer.modifier_set.HasAnyOf(KeywordModifierSet::Template);

  auto decl_block_id = context.inst_block_stack().Pop();

  // Add the constraint declaration.
  auto constraint_decl = SemIR::NamedConstraintDecl{
      SemIR::TypeType::TypeId, SemIR::NamedConstraintId::None, decl_block_id};
  auto decl_inst_id = AddPlaceholderInst(context, node_id, constraint_decl);

  SemIR::NamedConstraint constraint_info = {
      name_context.MakeEntityWithParamsBase(name, decl_inst_id,
                                            /*is_extern=*/false,
                                            SemIR::LibraryNameId::None),
      {.is_template = is_template}};

  DiagnoseIfGenericMissingExplicitParameters(context, constraint_info);

  // Check whether this is a redeclaration.
  SemIR::ScopeLookupResult lookup_result =
      context.decl_name_stack().LookupOrAddName(
          name_context, decl_inst_id, introducer.modifier_set.GetAccessKind());
  if (TryMergeRedecl(context, name_context, lookup_result,
                     MergeRedeclEntityInfo<SemIR::NamedConstraint>{
                         .new_entity_decl = constraint_decl,
                         .new_entity = constraint_info},
                     is_definition)) {
    auto& prev_constraint_info =
        context.named_constraints().Get(constraint_decl.named_constraint_id);
    // Redeclarations must agree on `template`. `MergeDefinition` leaves the
    // stored flag alone, so a disagreement is still visible here. Recover as a
    // template constraint, the permissive mode: a `fn` member of the definition
    // is then a requirement rather than a cascade of
    // `FunctionInNonTemplateConstraint`.
    if (prev_constraint_info.is_template != is_template) {
      DiagnoseNamedConstraintTemplateMismatch(
          context, prev_constraint_info.name_id, SemIR::LocId(decl_inst_id),
          SemIR::LocId(lookup_result.target_inst_id()));
      prev_constraint_info.is_template = true;
    }
    FinishGenericRedecl(context, prev_constraint_info.generic_id);
  } else {
    // Create a new named constraint if this isn't a valid redeclaration.
    constraint_info.generic_id = BuildGenericDecl(context, decl_inst_id);
    constraint_decl.named_constraint_id =
        context.named_constraints().Add(constraint_info);
    if (constraint_info.has_parameters()) {
      constraint_decl.type_id = GetGenericNamedConstraintType(
          context, constraint_decl.named_constraint_id,
          context.scope_stack().PeekSpecificId());
    }
  }

  // Write the completed NamedConstraintDecl instruction.
  ReplaceInstBeforeConstantUse(context, decl_inst_id, constraint_decl);

  return {constraint_decl.named_constraint_id, decl_inst_id};
}

auto HandleParseNode(Context& context, Parse::NamedConstraintDeclId node_id)
    -> bool {
  BuildNamedConstraintDecl(context, node_id, /*is_definition=*/false);
  context.decl_name_stack().PopScope();
  return true;
}

auto HandleParseNode(Context& context,
                     Parse::NamedConstraintDefinitionStartId node_id) -> bool {
  auto [named_constraint_id, decl_inst_id] =
      BuildNamedConstraintDecl(context, node_id, /*is_definition=*/true);
  auto& constraint_info = context.named_constraints().Get(named_constraint_id);

  // TODO: Support for `template constraint`.
  // `Self` is a checked-phase binding in a `template constraint` too, since a
  // template-phase `Self` made the names of the body that depend on it
  // template-dependent in non-template code. A requirement's signature is
  // therefore checked at the definition as an interface member's is.
  bool is_template = false;

  // Track that this declaration is the definition.
  CARBON_CHECK(!constraint_info.has_definition_started(),
               "Can't merge with defined named constraints.");
  constraint_info.definition_id = decl_inst_id;
  constraint_info.scope_without_self_id = context.name_scopes().Add(
      decl_inst_id, SemIR::NameId::None, constraint_info.parent_scope_id);

  StartGenericDefinition(context, constraint_info.generic_id);

  context.inst_block_stack().Push();

  // Enter the constraint-without-self scope, which is used for the Self
  // instruction, since it needs to reference the constraint (without-self)
  // generic. Self can't reference the constraint-with-self generic since it's a
  // parameter to the generic.
  context.scope_stack().PushForEntity(
      decl_inst_id, constraint_info.scope_without_self_id,
      context.generics().GetSelfSpecific(constraint_info.generic_id));

  // Declare and introduce `Self`. We model `Self` as a symbolic binding whose
  // type is the named constraint, excluding any other interfaces mentioned by
  // `require` declarations. This makes it an empty facet type.
  SemIR::TypeId self_type_id = GetNamedConstraintType(
      context, named_constraint_id,
      context.generics().GetSelfSpecific(constraint_info.generic_id));
  constraint_info.self_param_id = AddSelfSymbolicBindingToScope(
      context, node_id, self_type_id, constraint_info.scope_without_self_id,
      is_template);

  // Start the declaration of constraint-with-self.
  StartGenericDecl(context);

  // Push `Self` as a parameter of the constraint-with-self.
  context.scope_stack().PushCompileTimeBinding(constraint_info.self_param_id);

  // Add the interface-with-self declaration and build the generic for it. This
  // captures the `interface_info.self_param_id` as a parameter of the generic.
  auto constraint_with_self_decl = SemIR::NamedConstraintWithSelfDecl{
      .named_constraint_id = named_constraint_id};
  auto decl_with_self_inst_id =
      AddPlaceholderInst(context, node_id, constraint_with_self_decl);
  auto generic_with_self_id = BuildGenericDecl(context, decl_with_self_inst_id);
  constraint_info.generic_with_self_id = generic_with_self_id;
  ReplaceInstBeforeConstantUse(context, decl_with_self_inst_id,
                               constraint_with_self_decl);

  constraint_info.scope_with_self_id =
      context.name_scopes().Add(decl_with_self_inst_id, SemIR::NameId::None,
                                constraint_info.scope_without_self_id);

  // Start the definition of constraint-with-self.
  StartGenericDefinition(context, constraint_info.generic_with_self_id);

  // Enter a scope for the constraint-with-self.
  context.scope_stack().PushForEntity(
      decl_with_self_inst_id, constraint_info.scope_with_self_id,
      context.generics().GetSelfSpecific(constraint_info.generic_with_self_id));

  constraint_info.body_block_without_self_id =
      context.inst_block_stack().PeekOrAdd();

  context.inst_block_stack().Push();

  constraint_info.body_block_with_self_id =
      context.inst_block_stack().PeekOrAdd();

  context.require_impls_stack().Push(named_constraint_id);

  context.node_stack().Push(node_id, named_constraint_id);
  return true;
}

// Returns the kind of the first parameter of `function` that is a tuple pattern
// or an expression pattern, directly or under `var` or a default value (a
// `DefaultValuePattern` wraps its subpattern as `var` does), or that is a struct
// pattern with an expression pattern anywhere in it. Returns `std::nullopt` if
// there is none.
static auto GetRefusedParamPatternKind(Context& context,
                                       const SemIR::Function& function)
    -> std::optional<SemIR::InstKind> {
  for (auto param_patterns_id :
       {function.implicit_param_patterns_id, function.param_patterns_id}) {
    for (auto pattern_id :
         context.inst_blocks().GetOrEmpty(param_patterns_id)) {
      bool in_struct_pattern = false;
      llvm::SmallVector<SemIR::InstId> worklist = {pattern_id};
      while (!worklist.empty()) {
        pattern_id = worklist.pop_back_val();
        auto pattern = context.insts().Get(pattern_id);
        if (auto var_pattern = pattern.TryAs<SemIR::AnyVarPattern>()) {
          worklist.push_back(var_pattern->subpattern_id);
          continue;
        }
        if (auto default_pattern =
                pattern.TryAs<SemIR::DefaultValuePattern>()) {
          worklist.push_back(default_pattern->subpattern_id);
          continue;
        }
        if (pattern.Is<SemIR::ExprPattern>() ||
            (pattern.Is<SemIR::TuplePattern>() && !in_struct_pattern)) {
          return pattern.kind();
        }
        in_struct_pattern = true;
        llvm::append_range(worklist,
                           context.inst_blocks().GetOrEmpty(
                               GetAggregatePatternElements(context, pattern_id)));
      }
    }
  }
  return std::nullopt;
}

// Collects the structural member requirements of a `template constraint` at
// its `}`: the `FunctionDecl` instructions of its with-self body block, in
// declaration order. A declaration is a requirement only if it is declared
// directly in the constraint-with-self scope and has no compile-time parameters
// of its own beyond the with-self generic's (a parameterized requirement is
// diagnosed as a TODO by `BuildFunctionDecl` and is not collected). A
// requirement with a tuple pattern or an expression pattern parameter is
// diagnosed as a TODO here and is not collected, since the signature comparison
// fails fatally on an `ExprPattern` pair (merge.cpp `CheckRedeclParam`, as it
// does for an impl of an interface with such a member).
//
// TODO: Accept a tuple pattern, which the comparison handles as it does a
// struct pattern.
static auto CollectStructuralMembers(
    Context& context, const SemIR::NamedConstraint& constraint_info)
    -> SemIR::InstBlockId {
  auto with_self_binding_count =
      context.inst_blocks()
          .Get(context.generics()
                   .Get(constraint_info.generic_with_self_id)
                   .bindings_id)
          .size();
  llvm::SmallVector<SemIR::InstId> members;
  for (auto inst_id :
       context.inst_blocks().Get(constraint_info.body_block_with_self_id)) {
    auto fn_decl = context.insts().TryGetAs<SemIR::FunctionDecl>(inst_id);
    if (!fn_decl) {
      continue;
    }
    const auto& function = context.functions().Get(fn_decl->function_id);
    if (function.parent_scope_id != constraint_info.scope_with_self_id) {
      continue;
    }
    auto binding_count =
        function.generic_id.has_value()
            ? context.inst_blocks()
                  .Get(context.generics().Get(function.generic_id).bindings_id)
                  .size()
            : 0;
    if (binding_count != with_self_binding_count) {
      continue;
    }
    if (auto refused_kind = GetRefusedParamPatternKind(context, function)) {
      context.TODO(inst_id,
                   *refused_kind == SemIR::TuplePattern::Kind
                       ? "tuple pattern parameter in `template constraint`"
                       : "expression pattern parameter in `template "
                         "constraint`");
      continue;
    }
    members.push_back(inst_id);
  }
  return context.inst_blocks().Add(members);
}

auto HandleParseNode(Context& context,
                     Parse::NamedConstraintDefinitionId /*node_id*/) -> bool {
  auto named_constraint_id =
      context.node_stack()
          .Pop<Parse::NodeKind::NamedConstraintDefinitionStart>();
  // Pop the body_block_with_self.
  context.inst_block_stack().Pop();

  auto require_impls_block_id = context.require_impls_blocks().Add(
      context.require_impls_stack().PeekTop());
  context.require_impls_stack().Pop();

  auto& constraint_info = context.named_constraints().Get(named_constraint_id);
  if (!constraint_info.complete) {
    constraint_info.require_impls_block_id = require_impls_block_id;
    if (constraint_info.is_template) {
      constraint_info.structural_members_id =
          CollectStructuralMembers(context, constraint_info);
    }
    // TODO: Do something with `alias` statements in the body of the
    // constraint.
    constraint_info.complete = true;
  }

  // Finish the definition of constraint-with-self.
  FinishGenericDefinition(context, constraint_info.generic_with_self_id);

  // Pop the body_block_without_self.
  context.inst_block_stack().Pop();

  // Finish the definition of interfconstraintace-without-self.
  FinishGenericDefinition(context, constraint_info.generic_id);

  // The decl_name_stack and scopes are popped by `ProcessNodeIds`.
  return true;
}

}  // namespace Carbon::Check
