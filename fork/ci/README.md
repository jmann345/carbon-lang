<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Google Cloud Build CI Fallback

Primary CI for this fork is GitHub-hosted `.github/workflows/fork_ci.yaml`
(free 4 vCPU / 16 GB RAM runners on public repositories, within limits). This
directory provides an **optional, untested Google Cloud Build backup** funded by
Cloud Build's 2,500 free `e2-standard-2` build-minutes/month and the owner's
monthly Google Developer Program Cloud credits ($10/month with Google AI Pro).

> **Status:** The Cloud Build configs below have **not yet been executed**
> end-to-end; validate them on a dry run before relying on them.

## Cost & Billing Guardrails (Read First)

<!-- google-doc-style-ignore -->

-   **GCP budget alerts do NOT automatically stop spending.** To guarantee $0
    extra card charges:
    -   Use a **Prepay billing account** (from Google AI Studio) with
        **Auto-Reload turned OFF** (or Monthly Auto-Charge Limit set to `$0`),
        so builds stop cleanly when monthly credits hit `$0`.
    -   If using a postpaid GCP billing account instead, wire GCP's standard
        Budget Pub/Sub kill Cloud Function at `$8.50` to unlink billing
        automatically.
-   **Machine-type defaults (important):** `fork/ci/cloudbuild.yaml` uses the
    default `e2-standard-2` pool (2,500 free build-minutes/month, 8 GB RAM with
    `--local_ram_resources=6144`). By contrast, `fork/ci/cloudbuild-image.yaml`
    and `fork/ci/cloudbuild-autoupdate.yaml` currently specify billed
    `E2_HIGHCPU_8` ($0.0156/min from minute 1, not covered by the free tier);
    remove `machineType: 'E2_HIGHCPU_8'` if you want those runs on the free
    `e2-standard-2` pool as well.
-   **Remote cache:** Upstream's public read-only GCS Bazel cache
    (`https://storage.googleapis.com/carbon-builds-github-v1`) runs at intra-GCP
    speeds; `fork/ci/Dockerfile` installs LLVM 21.1.8 at `/home/runner/llvm` to
    match upstream's `github-action-ubuntu-22.04` cache key.

## Optional Setup (Only If Needed as Backup)

1.  **Claim monthly credits and disable auto-reload:**
    -   Sign into Google AI Studio (`https://aistudio.google.com`) with your
        Google AI Pro account, claim the Google Developer Program Cloud credits,
        and confirm Prepay **Auto-Reload is OFF**.

2.  **Enable APIs and build the builder image once:**

    ```bash
    export PROJECT_ID="carbon-fork-ci"
    gcloud config set project "$PROJECT_ID"
    gcloud services enable cloudbuild.googleapis.com artifactregistry.googleapis.com

    gcloud artifacts repositories create carbon-ci \
      --repository-format=docker \
      --location=us-central1 \
      --description="Carbon fork CI builder image"

    gcloud builds submit --config=fork/ci/cloudbuild-image.yaml .
    ```

3.  **Run an on-demand build or golden autoupdate:**

    ```bash
    # Free-tier e2-standard-2 gate run:
    gcloud builds submit --config=fork/ci/cloudbuild.yaml .

    # On-demand golden autoupdate (emits autoupdate.patch into GCS):
    gcloud builds submit \
      --config=fork/ci/cloudbuild-autoupdate.yaml \
      --substitutions=_PATCH_BUCKET=<your-bucket> .
    ```

<!-- google-doc-style-resume -->
