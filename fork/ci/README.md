<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Google Cloud Build CI Setup

This directory replaces disabled GitHub Actions with **Google Cloud Build** as
the fork's authoritative Bazel verification gate, funded by the owner's monthly
Google Developer Program Cloud credits ($10/month with Google AI Pro).

## Why Cloud Build works well here

-   Upstream Carbon's public read-only Bazel remote cache lives in Google Cloud
    Storage (`https://storage.googleapis.com/carbon-builds-github-v1`), giving
    Cloud Build intra-GCP download speeds.
-   `fork/ci/Dockerfile` pre-bakes Ubuntu 22.04, LLVM 21.1.8 (at
    `/home/runner/llvm` to match upstream's `github-action-ubuntu-22.04` Bazel
    cache key), Bazelisk, `uv`, and Node 20.
-   `E2_HIGHCPU_8` costs $0.016/build-minute (~$0.08 to $0.16 per PR gate run),
    so $10/month covers roughly 60 to 125 full Bazel + conformance runs.

## One-time owner setup (about 5 minutes)

<!-- google-doc-style-ignore -->

1.  **Claim monthly credits and set a budget alert:**
    -   Sign into Google AI Studio (`https://aistudio.google.com`) with your
        Google AI Pro account and claim the Google Developer Program Cloud
        credits on your GCP billing account.
    -   In GCP Console → **Billing → Budgets & alerts**, create a monthly budget
        of **$8** with email alerts at 50%, 80%, and 100%.

2.  **Create a GCP project and enable APIs:**

    ```bash
    export PROJECT_ID="carbon-fork-ci"   # or your existing project ID
    gcloud config set project "$PROJECT_ID"
    gcloud services enable cloudbuild.googleapis.com artifactregistry.googleapis.com
    ```

3.  **Create the Artifact Registry repository and build the builder image
    once:**

    ```bash
    gcloud artifacts repositories create carbon-ci \
      --repository-format=docker \
      --location=us-central1 \
      --description="Carbon fork CI builder image"

    gcloud builds submit --config=fork/ci/cloudbuild-image.yaml .
    ```

4.  **Connect GitHub PR triggers (Cloud Build GitHub App):**
    -   In GCP Console → **Cloud Build → Triggers → Connect repository (2nd
        gen)**, authorize the Google Cloud Build GitHub App on
        `jmann345/carbon-lang`.
    -   Create one PR trigger:
        -   **Event:** Pull request (targeting `^trunk$`)
        -   **Configuration:** Cloud Build configuration file →
            `fork/ci/cloudbuild.yaml`
        -   **Comment control:** Require approval for external PRs (your own
            account PRs trigger automatically).
    -   Every PR against `trunk` will now receive an authoritative Cloud Build
        check running `prek`, `bazel test //toolchain/...`,
        `fork/conformance/runner.py`, and diff-scoped `clangd-tidy`.

5.  **(Optional) On-demand golden autoupdate:**
    -   Create a GCS bucket (`gs://<your-bucket>`) with a 7-day lifecycle rule,
        then run:

        ```bash
        gcloud builds submit \
        --config=fork/ci/cloudbuild-autoupdate.yaml \
        --substitutions=_PATCH_BUCKET=<your-bucket> .
        ```

    -   Download `autoupdate.patch` from the build artifacts URL and apply it
        with `git apply` — never hand-edit golden `CHECK` lines.

<!-- google-doc-style-resume -->
