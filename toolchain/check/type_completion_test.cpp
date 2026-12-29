// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/type_completion.h"

#include <gtest/gtest.h>

#include "toolchain/check/context.h"
#include "toolchain/check/diagnostic_emitter.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/type.h"
#include "toolchain/diagnostics/consumer.h"
#include "toolchain/parse/parse.h"
#include "toolchain/parse/tree_and_subtrees.h"
#include "toolchain/sem_ir/file.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"
#include "toolchain/testing/compile_helper.h"

namespace Carbon::Check {
namespace {

TEST(TypeCompletion, ChoiceAlternativeMovement) {
  Testing::CompileHelper helper;
  auto [tokens, values] = helper.GetTokenizedBufferWithSharedValueStore("");
  auto tree = Parse::Parse(tokens, Parse::ParseOptions());
  Parse::TreeAndSubtrees subtrees(tokens, tree);
  auto get_tree = [&]() -> const Parse::TreeAndSubtrees& { return subtrees; };
  auto getters =
      Parse::GetTreeAndSubtreesStore::MakeWithExplicitSize(1, get_tree);
  SemIR::File file(&tree, SemIR::CheckIRId(0), tree.packaging_decl(), values,
                   "layout.carbon");
  DiagnosticEmitter emitter(&Diagnostics::ConsoleConsumer(), &getters, &file);
  Context context(&emitter, get_tree, &file, /*imported_ir_count=*/2,
                  /*total_ir_count=*/1, /*vlog_stream=*/nullptr);

  // The checker still rejects a native payload requiring a real move.
  // Model only that completed leaf. Complete all tuples and enclosing
  // storage through the checker.
  auto boolean = SemIR::BoolType::TypeInstId;
  auto wide = GetTupleType(context, {boolean, boolean});
  CompleteTypeOrCheckFail(context, wide);
  auto leaf_fields = file.struct_type_fields().AddCanonical(
      {{.name_id = SemIR::NameId::ForIdentifier(file.identifiers().Add("n")),
        .type_inst_id = boolean}});
  auto leaf = GetStructType(context, leaf_fields);
  auto info =
      file.types().GetCompleteTypeInfo(GetSingletonType(context, boolean));
  info.value_repr.type_id = leaf;
  info.value_repr.aggregate_kind = SemIR::ValueRepr::ValueAndObjectAggregate;
  info.object_layout.has_nontrivial_move = true;
  file.types().SetComplete(leaf, info);

  auto singleton = [&](SemIR::TypeId part) {
    auto tuple = GetTupleType(context, {file.types().GetTypeInstId(part)});
    CompleteTypeOrCheckFail(context, tuple);
    return tuple;
  };
  auto narrow = singleton(leaf);

  auto layout = [&](SemIR::TypeId id) {
    return file.types().GetCompleteTypeInfo(id).object_layout;
  };
  auto repr = [&](SemIR::TypeId first, SemIR::TypeId second,
                  SemIR::NameId name = SemIR::NameId::ChoicePayload) {
    auto fields = file.struct_type_fields().AddCanonical(
        {{.name_id = SemIR::NameId::ForIdentifier(file.identifiers().Add("A")),
          .type_inst_id = file.types().GetTypeInstId(first)},
         {.name_id = SemIR::NameId::ForIdentifier(file.identifiers().Add("B")),
          .type_inst_id = file.types().GetTypeInstId(second)}});
    auto region = EvalOrAddInst(
        context, SemIR::LocId::None,
        SemIR::CustomLayoutType{
            .type_id = SemIR::TypeType::TypeId,
            .fields_id = fields,
            .layout_id = GetChoicePayloadLayout(context, fields)});
    auto region_id = file.types().GetTypeInstIdForTypeConstantId(region);
    auto object_fields = file.struct_type_fields().AddCanonical(
        {{.name_id = SemIR::NameId::ChoiceDiscriminant,
          .type_inst_id = boolean},
         {.name_id = name, .type_inst_id = region_id}});
    auto object = GetStructType(context, object_fields);
    CompleteTypeOrCheckFail(context, object);
    auto region_type = file.types().GetTypeIdForTypeInstId(region_id);
    EXPECT_EQ(layout(region_type).has_nontrivial_move,
              layout(first).has_nontrivial_move ||
                  layout(second).has_nontrivial_move);
    return object;
  };

  auto ordinary = repr(wide, wide);
  auto mixed = repr(wide, narrow);
  EXPECT_EQ(layout(mixed).size, layout(ordinary).size);
  EXPECT_EQ(layout(mixed).alignment, layout(ordinary).alignment);
  ASSERT_TRUE(layout(narrow).has_nontrivial_move);
  EXPECT_FALSE(layout(ordinary).has_nontrivial_move);
  EXPECT_TRUE(layout(mixed).has_nontrivial_move);
  EXPECT_TRUE(SemIR::IsAssignedThroughTemporary(file, ordinary));
  EXPECT_FALSE(SemIR::IsAssignedThroughTemporary(file, mixed));
  EXPECT_TRUE(layout(repr(narrow, wide)).has_nontrivial_move);

  // The region carries its restriction under any field name.
  auto name = SemIR::NameId::ForIdentifier(file.identifiers().Add("payload"));
  EXPECT_TRUE(layout(repr(wide, narrow, name)).has_nontrivial_move);

  // A nested arm embeds the inner object. A pointer merely names it.
  auto nested = repr(wide, singleton(mixed));
  EXPECT_TRUE(layout(nested).has_nontrivial_move);
  auto pointer = GetPointerType(context, file.types().GetTypeInstId(mixed));
  auto indirect = repr(wide, singleton(pointer));
  EXPECT_TRUE(SemIR::IsAssignedThroughTemporary(file, indirect));

  auto value = file.types().GetValueRepr(mixed);
  ASSERT_EQ(value.kind, SemIR::ValueRepr::Pointer);
  auto elementwise = file.GetPointeeType(value.type_id);
  ASSERT_TRUE(file.types().IsComplete(elementwise));
  EXPECT_FALSE(layout(elementwise).has_nontrivial_move);
}

}  // namespace
}  // namespace Carbon::Check
