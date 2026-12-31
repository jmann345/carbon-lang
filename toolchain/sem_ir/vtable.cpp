// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/sem_ir/vtable.h"

#include "toolchain/base/value_store_impl.h"
#include "toolchain/sem_ir/file.h"

namespace Carbon::SemIR {

auto VtableFields::GetIntroducerId(const File& sem_ir, size_t index) const
    -> InstId {
  auto introducers = sem_ir.inst_blocks().GetOrEmpty(carbon_introducers_id);
  return !introducers.empty() && introducers[index].has_value()
             ? introducers[index]
             : sem_ir.inst_blocks().Get(virtual_functions_id)[index];
}

}  // namespace Carbon::SemIR

namespace Carbon {
template class ValueStore<SemIR::VtableId, SemIR::Vtable,
                          Tag<SemIR::CheckIRId>>;
}  // namespace Carbon
