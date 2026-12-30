// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/context.h"
#include "toolchain/check/handle.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/operand_end.h"
#include "toolchain/check/type.h"

namespace Carbon::Check {

auto HandleParseNode(Context& context, Parse::TupleLiteralStartId node_id)
    -> bool {
  context.node_stack().Push(node_id);
  context.param_and_arg_refs_stack().Push();
  return true;
}

auto HandleParseNode(Context& context, Parse::TupleLiteralCommaId /*node_id*/)
    -> bool {
  context.param_and_arg_refs_stack().ApplyComma();
  if (context.node_stack().PeekIs(Parse::NodeKind::CallExprStart) ||
      context.node_stack().PeekIs(Parse::NodeKind::TupleLiteralStart)) {
    RecordOperandEnd(
        context,
        context.param_and_arg_refs_stack().PeekCurrentBlockContents().back());
  }
  return true;
}

auto HandleParseNode(Context& context, Parse::TupleLiteralId node_id) -> bool {
  auto refs_id = context.param_and_arg_refs_stack().EndAndPop(
      Parse::NodeKind::TupleLiteralStart);

  context.node_stack()
      .PopAndDiscardSoloNodeId<Parse::NodeKind::TupleLiteralStart>();
  const auto& inst_block = context.inst_blocks().Get(refs_id);
  // An element of a pack type is a segment of the tuple, and its type the
  // segment of the tuple's type: "For a `...` tuple element expression or
  // pattern, the segments of the operand's type pack become segments of the
  // type of the enclosing tuple" (docs/design/variadics.md, "Iterative
  // typechecking of pack expansions"). A tuple of more than one segment is not
  // implemented.
  bool has_segment = false;
  for (auto inst : inst_block) {
    if (context.types().Is<SemIR::PackType>(
            context.insts().Get(inst).type_id())) {
      if (has_segment) {
        return context.TODO(node_id, "tuple with more than one pack segment");
      }
      has_segment = true;
    }
  }
  llvm::SmallVector<SemIR::InstId> type_inst_ids;
  type_inst_ids.reserve(inst_block.size());
  for (auto inst : inst_block) {
    type_inst_ids.push_back(
        context.types().GetTypeInstId(context.insts().Get(inst).type_id()));
  }
  auto type_id = GetTupleType(context, type_inst_ids);

  auto value_id = AddInst<SemIR::TupleLiteral>(
      context, node_id, {.type_id = type_id, .elements_id = refs_id});
  SetLiteralOperands(context, value_id, refs_id);
  context.node_stack().Push(node_id, value_id);
  return true;
}

}  // namespace Carbon::Check
