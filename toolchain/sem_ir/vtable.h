// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_SEM_IR_VTABLE_H_
#define CARBON_TOOLCHAIN_SEM_IR_VTABLE_H_

#include "toolchain/base/value_store.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::SemIR {

// Vtable-specific fields.
struct VtableFields {
  // The class this is the vtable for.
  ClassId class_id;

  // One instruction per physical function slot. A Carbon virtual introduced
  // on a C++ vtable has a C++ slot followed by a Carbon slot. Only the slot
  // of the current implementation holds a function here. The other slot,
  // destructor entries and unused slots contain InstId::None.
  InstBlockId virtual_functions_id;

  // Optional parallel block of original Carbon signatures in this class's
  // specific. Unlike the SpecificId on a ThunkInfo, these instructions
  // are specialized again when a derived class inherits a slot.
  // A native slot records its first declaration when overridden.
  // On a C++ table each pair records its introducer at the Carbon slot,
  // even if the C++ slot is active. All other slots contain InstId::None.
  InstBlockId carbon_introducers_id = InstBlockId::None;

  // The first dynamic class determines the layout. Carbon roots use relative
  // entries. A C++ root uses an Itanium vtable emitted by Clang. A virtual
  // introduced by C++ always has a single slot.
  bool carbon_native_vtable = true;
};

struct Vtable : public VtableFields, public Printable<Vtable> {
  auto Print(llvm::raw_ostream& out) const -> void {
    out << "{class: " << class_id << ", {";
    virtual_functions_id.Print(out);
    if (carbon_introducers_id.has_value()) {
      out << "}, {introducers: " << carbon_introducers_id;
    }
    out << "}}";
  }
};

using VtableStore = ValueStore<VtableId, Vtable, Tag<CheckIRId>>;

}  // namespace Carbon::SemIR

namespace Carbon {
extern template class ValueStore<SemIR::VtableId, SemIR::Vtable,
                                 Tag<SemIR::CheckIRId>>;
}  // namespace Carbon

#endif  // CARBON_TOOLCHAIN_SEM_IR_VTABLE_H_
