// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/handle.h"
#include "toolchain/sem_ir/inst.h"

namespace Carbon::Check {

auto HandleParseNode(Context& context, Parse::ExprStatementId /*node_id*/)
    -> bool {
  DiscardExpr(context, context.node_stack().PopExpr());
  // TODO: Keep rejecting concrete cleanups until discarded objects with a
  // by-copy representation get cleanups too. Otherwise an inner temporary
  // can be destroyed while its enclosing call's result leaks.
  if (const auto& stack = context.pack_expansion_stack();
      !stack.empty() &&
      stack.back().kind == Context::PackExpansionScope::Kind::Statement) {
    for (auto cleanup_id :
         context.scope_stack().GetCleanupsSince(stack.back().cleanup_depth)) {
      if (!IsActionCleanup(context, cleanup_id)) {
        return context.TODO(SemIR::LocId(stack.back().start_node_id),
                            "pack expansion element that needs a cleanup");
      }
    }
  }
  AddAndDiscardTemporaryCleanups(context);
  return true;
}

}  // namespace Carbon::Check
