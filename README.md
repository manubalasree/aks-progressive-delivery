# Progressive delivery on Azure Kubernetes Service

This lab uses Terraform and Terragrunt to provision dev and prod AKS clusters. Argo CD deploys Google’s Online Boutique demo, and Argo Rollouts manages blue-green releases for its frontend.

The AKS lab verified post-promotion rollback and the dev-to-prod health gate with both Applications tracking one branch. The current manifests add a promotion PR from `dev` to `main`. That branch-based workflow has been checked in configuration and awaits a live run.

```mermaid
flowchart LR
    GHCR["GHCR · frontend:lab"] --> Updater["Image Updater"]
    Updater --> DevBranch["Git · dev"]
    DevBranch -->|"dev Application watches"| CD["Argo CD on Dev AKS"]
    DevBranch -->|"Reviewed promotion PR"| Main["Git · main"]
    Main -->|"prod Application watches"| CD
    CD --> Dev["Dev AKS · Online Boutique"]
    CD -->|"RollingSync gates prod"| Prod["Prod AKS · Online Boutique"]
```

## Delivery patterns

- Deploy Google’s Online Boutique to two AKS clusters using one Argo CD instance and an ApplicationSet for dev and prod.
- Use Argo Rollouts and analysis templates to smoke-test the preview before blue-green promotion and roll back automatically if post-promotion checks fail.
- Write frontend image digests to `dev` with Image Updater, then promote a tested digest to `main` through a pull request.
- Use ApplicationSet Progressive Syncs (`RollingSync`) to update one cluster at a time, starting with dev.
- Run a post-promotion failure drill to observe traffic rollback in dev and confirm that prod stays on its previous revision.

## Repository layout

| Path | Purpose |
| --- | --- |
| `infra/modules/aks/` | Shared Terraform module for AKS |
| `infra/live/{dev,prod}/` | Per-environment Terragrunt configuration with local state |
| `gitops/bootstrap/` | Argo CD ApplicationSet and optional Image Updater configuration |
| `gitops/boutique/` | Kustomize manifests for Online Boutique, the frontend Rollout, and smoke tests |

## Getting started

- Set the Azure inputs below in your terminal or an ignored `mise.local.toml`. Run `mise run lab:shell` from the repository root to open the infrastructure administrator shell, then run `terragrunt plan --working-dir infra/live/dev` to preview dev.
- Run `MISE_ENV=operator mise run lab:shell --cluster dev` or `MISE_ENV=operator mise run lab:shell --cluster prod` to connect the lab operator to a single cluster. Use `--cluster both` to refresh both contexts with dev selected. Both contexts share the operator kubeconfig, so use `kubectl --context aks-prod` for prod commands if you have multiple terminals open.
- For GitOps, install Argo CD with ApplicationSet Progressive Syncs enabled on dev and Argo Rollouts on each target cluster. If you fork this lab, set `repoURL` in `gitops/bootstrap/applicationset.yaml` to your fork. Create and push a `dev` branch from the known-good `main` baseline before applying the ApplicationSet to dev. To include prod, register it in Argo CD with the label `lab.virtmicro.com/stage=prod`.
- To use Image Updater, install its controller, set the frontend image in `gitops/bootstrap/image-updater.yaml`, and configure the `boutique-git-write` Secret before applying the manifest.

### Local Azure inputs

Add these under `[env]` in the ignored `mise.local.toml`, or export the same variables in your shell:

```toml
[env]
ARM_SUBSCRIPTION_ID = "YOUR_SUBSCRIPTION_ID"
AZURE_TENANT_ID = "YOUR_TENANT_ID"
AKS_OPERATOR_UPN = "YOUR_OPERATOR_UPN"
AKS_ENTRA_ADMIN_OBJECT_ID = "YOUR_OPERATOR_OBJECT_ID"
AKS_LAB_SUFFIX = "lab"
```

For an existing deployment, reuse its naming suffix, subscription, operator Object ID, and per-environment region before planning.

### Promote an image to prod

1. Publish an updated image to the tracked tag. Image Updater writes its digest to `dev`.
2. Wait for `boutique-dev` to be Synced and Healthy at the exact revision you intend to promote. Review the PR diff for failed drills or unrelated changes. If `dev` advances after testing, validate the new PR head before merging.
3. Merge the reviewed change into `main`. Argo CD can then sync `boutique-prod`, subject to the existing RollingSync health gate.

Configure GitHub branch protection or a ruleset on `main` to require pull requests. Keep the updater identity outside the bypass list. This protects the approval step from direct pushes.

### GitHub PAT for Image Updater

Argo CD can read the public repository without credentials. Image Updater needs a [fine-grained GitHub PAT](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens) to push image updates back to Git.

- **Resource owner** — The account or organization that owns your lab repository.
- **Repository access** — Select **Only select repositories** and choose your lab repository.
- **Repository permissions** — Set **Contents** to **Read and write**. GitHub includes **Metadata: Read** automatically.

Put your GitHub username and the PAT in the `boutique-git-write` Secret in the `argocd` namespace using the `username` and `password` keys. The token holder needs push access to `dev`. Keep the token out of Git.
