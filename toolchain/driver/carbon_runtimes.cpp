// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/driver/carbon_runtimes.h"

#include <filesystem>
#include <iterator>
#include <string>
#include <string_view>
#include <utility>
#include <variant>

#include "common/check.h"
#include "common/error.h"
#include "common/filesystem.h"
#include "common/vlog.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/StringRef.h"
#include "llvm/Object/Archive.h"
#include "llvm/Object/ArchiveWriter.h"
#include "llvm/Support/Error.h"
#include "llvm/Support/FormatAdapters.h"
#include "llvm/Support/FormatVariadic.h"
#include "llvm/Support/Path.h"
#include "llvm/Support/raw_ostream.h"
#include "llvm/TargetParser/Triple.h"
#include "toolchain/base/install_paths.h"
#include "toolchain/base/runtimes_build_info.h"

namespace Carbon {

CarbonRuntimesBuilderBase::CarbonRuntimesBuilderBase(
    DriverEnv* driver_env, const CodegenOptions* codegen_options)
    : compile_options_(codegen_options),
      compile_driver_(&compile_options_),
      driver_env_(driver_env),
      install_root_(driver_env->installation->root()),
      result_(Error("Did not finish building the Carbon runtimes!")) {
  // Compile the explicit list of Core files directly without reading manifests,
  // while keeping implicit prelude imports enabled so non-prelude Core units
  // import the prelude. Prelude units themselves skip the implicit import.
  compile_options_.prelude_import = true;
  compile_options_.custom_core = true;
  compile_options_.include_carbon_core = false;
}

CarbonCoreBuilder::CarbonCoreBuilder(DriverEnv* driver_env, Runtimes* runtimes,
                                     const CodegenOptions* codegen_options)
    : CarbonRuntimesBuilderBase(driver_env, codegen_options) {
  auto build_dir_or_error = runtimes->Build(Runtimes::CarbonCore);
  if (!build_dir_or_error.ok()) {
    result_ = std::move(build_dir_or_error).error();
    return;
  }
  auto build_dir = *std::move(build_dir_or_error);
  if (std::holds_alternative<std::filesystem::path>(build_dir)) {
    // Reuse cached build.
    result_ = std::get<std::filesystem::path>(std::move(build_dir));
    return;
  }

  runtimes_builder_ = std::get<Runtimes::Builder>(std::move(build_dir));
  lib_path_ = std::filesystem::path(std::string_view(ArchiveRelativePath))
                  .parent_path();
}

auto CarbonCoreBuilder::Build() && -> ErrorOr<std::filesystem::path> {
  // If we didn't make a Builder in the constructor we either encountered an
  // error or an already cached build, return the result.
  if (!runtimes_builder_) {
    return std::move(result_);
  }

  // Create the output directory for the archive and a staging directory for
  // intermediate object files.
  CARBON_RETURN_IF_ERROR(runtimes_builder_->dir().CreateDirectories(lib_path_));
  std::filesystem::path objs_path = "objs";
  CARBON_RETURN_IF_ERROR(runtimes_builder_->dir().CreateDirectories(objs_path));

  // Gather absolute paths to all Core source files (prelude + Core libraries)
  // into a stable backing vector before creating `llvm::StringRef` views.
  llvm::SmallVector<std::string> core_source_files;
  core_source_files.reserve(
      std::size(RuntimesBuildInfo::CarbonCorePreludeSrcs) +
      std::size(RuntimesBuildInfo::CarbonCoreLibrarySrcs));
  auto add_src = [&](llvm::StringRef src) -> void {
    core_source_files.emplace_back(
        (install_root_ / std::filesystem::path(src.str())).native());
  };
  llvm::for_each(RuntimesBuildInfo::CarbonCorePreludeSrcs, add_src);
  llvm::for_each(RuntimesBuildInfo::CarbonCoreLibrarySrcs, add_src);
  compile_options_.input_filenames.reserve(core_source_files.size());
  for (const std::string& src : core_source_files) {
    compile_options_.input_filenames.emplace_back(src);
  }

  llvm::SmallVector<std::filesystem::path> obj_files;
  obj_files.reserve(core_source_files.size());
  auto install_root_length = install_root_.native().length();
  auto init_result = compile_driver_.Initialize(
      *driver_env_, [&](llvm::StringRef input_filename) -> std::string {
        // Make the input path relative to the install root, strip any leading
        // path separator, and replace `.carbon` with `.o`.
        auto relative_output_path =
            objs_path /
            std::filesystem::path(
                input_filename.substr(install_root_length).ltrim("/\\").str())
                .replace_extension(".o");

        // Create subdirectories relative to the builder's staging directory.
        auto mkdir_result = runtimes_builder_->dir().CreateDirectories(
            relative_output_path.parent_path());
        auto absolute_output_path =
            runtimes_builder_->path() / relative_output_path;
        CARBON_CHECK(
            mkdir_result.ok(),
            "Failed to make output subdirectory {0} while building Carbon "
            "Core.",
            absolute_output_path.parent_path());
        obj_files.push_back(absolute_output_path);
        return absolute_output_path.string();
      });
  if (!init_result) {
    return Error("Failed to initialize compiler driver for Carbon Core.");
  }

  auto compile_result = compile_driver_.Compile(*driver_env_);
  if (!compile_result.success) {
    return Error("Failed to compile Carbon Core.");
  }

  // Pack all compiled Core object files into a deterministic static archive so
  // linking resolves undefined Core symbols on demand without duplicating any
  // caller-supplied Core objects.
  {
    llvm::SmallVector<llvm::NewArchiveMember> archive_members;
    archive_members.reserve(obj_files.size());
    for (const auto& obj_path : obj_files) {
      auto member_or_err = llvm::NewArchiveMember::getFile(
          obj_path.native(), /*Deterministic=*/true);
      if (!member_or_err) {
        return Error(llvm::formatv(
            "Unable to read `{0}` object file: {1}", obj_path.native(),
            llvm::fmt_consume(member_or_err.takeError())));
      }
      member_or_err->MemberName =
          llvm::sys::path::filename(member_or_err->MemberName);
      archive_members.push_back(std::move(*member_or_err));
    }

    CARBON_ASSIGN_OR_RETURN(
        Filesystem::WriteFile archive_file,
        runtimes_builder_->dir().OpenWriteOnly(
            std::string_view(ArchiveRelativePath), Filesystem::CreateAlways));
    {
      llvm::Triple target_triple(compile_options_.codegen_options->target);
      llvm::raw_fd_ostream archive_os = archive_file.WriteStream();
      llvm::Error archive_err = llvm::writeArchiveToStream(
          archive_os, archive_members, llvm::SymtabWritingMode::NormalSymtab,
          target_triple.isOSDarwin() ? llvm::object::Archive::K_DARWIN
                                     : llvm::object::Archive::K_GNU,
          /*Deterministic=*/true, /*Thin=*/false);
      if (archive_err) {
        (void)std::move(archive_file).Close();
        return Error(llvm::toString(std::move(archive_err)));
      }
    }
    CARBON_RETURN_IF_ERROR(std::move(archive_file).Close());
  }

  // Remove the staging object files now that they are archived.
  if (auto rmtree_result = runtimes_builder_->dir().Rmtree(objs_path);
      !rmtree_result.ok()) {
    CARBON_VLOG_TO(driver_env_->vlog_stream,
                   "Unable to remove staging object directory `{0}` in Carbon "
                   "Core runtime: {1}\n",
                   objs_path, rmtree_result.error());
  }

  result_ = (*std::move(runtimes_builder_)).Commit();
  return std::move(result_);
}

}  // namespace Carbon
