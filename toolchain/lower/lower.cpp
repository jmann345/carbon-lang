// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/lower/lower.h"

#include <memory>
#include <optional>

#include "common/vlog.h"
#include "llvm/IR/Verifier.h"
#include "toolchain/lower/context.h"
#include "toolchain/lower/file_context.h"

namespace Carbon::Lower {

auto LowerToLLVM(
    llvm::LLVMContext& llvm_context,
    llvm::IntrusiveRefCntPtr<llvm::vfs::FileSystem> fs,
    const Parse::GetTreeAndSubtreesStore& tree_and_subtrees_getters,
    llvm::ArrayRef<const SemIR::File*> files, int total_ir_count,
    SemIR::GetInstNamerFn get_inst_namer, const LowerToLLVMOptions& options)
    -> std::unique_ptr<llvm::Module> {
  if (files.empty()) {
    auto empty = std::make_unique<llvm::Module>("empty", llvm_context);
    empty->setTargetTriple(options.target_triple);
    empty->setDataLayout(options.data_layout);
    return empty;
  }
  clang::CodeGenerator* generator = nullptr;
  for (const auto* file : files) {
    if (!generator && file->cpp_file()) {
      generator = file->cpp_file()->code_generator();
    }
  }
  Context context(&llvm_context, std::move(fs), options.want_debug_info,
                  &tree_and_subtrees_getters, generator,
                  files.front()->filename(), options.target_triple,
                  options.data_layout, total_ir_count, options.opt_level,
                  options.mangle_string_fingerprint, options.vlog_stream);

  const SemIR::InstNamer* inst_namer = nullptr;
  if (options.generate_inst_names) {
    inst_namer = &get_inst_namer();
  }
  context.SetFiles(files, options.consumer);
  for (const auto* file : files) {
    context.GetFileContext(file, files.size() == 1 ? inst_namer : nullptr)
        .LowerDefinitions();
  }

  std::unique_ptr<llvm::Module> module = std::move(context).Finalize();
  if (!module) {
    return nullptr;
  }

  if (options.vlog_stream) {
    CARBON_VLOG_TO(options.vlog_stream, "*** llvm::Module ***\n");
    module->print(*options.vlog_stream, /*AAW=*/nullptr,
                  /*ShouldPreserveUseListOrder=*/false,
                  /*IsForDebug=*/true);
  }

  if (options.llvm_verifier_stream) {
    CARBON_CHECK(!llvm::verifyModule(*module, options.llvm_verifier_stream));
  }

  return module;
}

}  // namespace Carbon::Lower
