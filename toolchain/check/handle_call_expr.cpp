// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/call.h"
#include "toolchain/check/context.h"
#include "toolchain/check/handle.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/operand_end.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/inst.h"

namespace Carbon::Check {

auto HandleParseNode(Context& context, Parse::CallExprStartId node_id) -> bool {
  auto name_id = context.node_stack().PopExpr();
  context.node_stack().Push(node_id, name_id);
  context.param_and_arg_refs_stack().Push();
  // The object of a method call is evaluated before the arguments.
  if (auto bound_method = SemIR::TryGetCalleeAsBoundMethod(
          context.sem_ir(), name_id, SemIR::SpecificId::None)) {
    RecordOperandEnd(context, bound_method->object_id);
  }
  return true;
}

auto HandleParseNode(Context& context, Parse::CallExprId node_id) -> bool {
  // Process the final explicit call argument now, but leave the arguments
  // block on the stack until the end of this function.
  context.param_and_arg_refs_stack().EndNoPop(Parse::NodeKind::CallExprStart);
  auto callee_id = context.node_stack().Pop<Parse::NodeKind::CallExprStart>();

  auto arg_ids = context.param_and_arg_refs_stack().PeekCurrentBlockContents();
  auto discard_object_end = [&] {
    if (auto bound_method = SemIR::TryGetCalleeAsBoundMethod(
            context.sem_ir(), callee_id, SemIR::SpecificId::None)) {
      DiscardOperandEnd(context, bound_method->object_id);
    }
  };
  if (arg_ids.empty()) {
    // Nothing is evaluated after the object.
    discard_object_end();
  }

  auto call_id = PerformCall(context, node_id, callee_id, arg_ids);

  // Some callees don't convert their arguments.
  discard_object_end();
  for (auto arg_id :
       context.param_and_arg_refs_stack().PeekCurrentBlockContents()) {
    DiscardOperandEnd(context, arg_id);
  }
  context.param_and_arg_refs_stack().PopAndDiscard();
  context.node_stack().Push(node_id, call_id);
  return true;
}

}  // namespace Carbon::Check
