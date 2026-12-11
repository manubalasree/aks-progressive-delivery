# Progressive delivery on Azure Kubernetes Service

**Status: Work in progress**

This lab uses Terraform and Terragrunt to provision dev and prod AKS clusters. Argo CD deploys Google’s Online Boutique demo, and Argo Rollouts manages blue-green releases for its frontend.

```mermaid
flowchart LR
    Git["Git · gitops/boutique"] --> CD["Argo CD ApplicationSet"]
    CD --> Dev["Dev AKS"]
    CD --> Prod["Prod AKS"]
    Dev -. "syncs first" .-> Prod
```

## What this lab will explore

- Deploy Google’s Online Boutique to two AKS clusters using one Argo CD instance and an ApplicationSet for dev and prod.
- Use Argo Rollouts and analysis templates to smoke-test the preview before blue-green promotion and roll back automatically if post-promotion checks fail.
- Automate frontend image updates with Argo CD Image Updater writing image digests back to Git.
- Use ApplicationSet Progressive Syncs (`RollingSync`) to update one cluster at a time, starting with dev.
- Introduce a deliberately buggy release to test both smoke-test stages and verify that a failed dev rollout blocks the sync to prod.

## Repository layout

| Path | Purpose |
| --- | --- |
| `infra/modules/aks/` | Shared Terraform module for AKS |
| `infra/live/{dev,prod}/` | Per-environment Terragrunt configuration with local state |
| `gitops/bootstrap/` | Argo CD ApplicationSet and optional Image Updater configuration |
| `gitops/boutique/` | Kustomize manifests for Online Boutique, the frontend Rollout, and smoke tests |

## Getting started

- Run `mise run lab:shell` from the repository root to open the infrastructure administrator shell. Set `ARM_SUBSCRIPTION_ID` and run `terragrunt plan` from `infra/live/dev` to preview the dev infrastructure.
- Run `MISE_ENV=operator mise run lab:shell --cluster dev` or `MISE_ENV=operator mise run lab:shell --cluster prod` to connect the lab operator to a single cluster. Use `--cluster both` to refresh both contexts with dev selected. Both contexts share the operator kubeconfig, so use `kubectl --context aks-prod` for prod commands if you have multiple terminals open.
- For GitOps, install Argo CD with ApplicationSet Progressive Syncs enabled on dev and Argo Rollouts on each target cluster. Apply `gitops/bootstrap/applicationset.yaml` to dev. To include prod, register it in Argo CD with the label `lab.virtmicro.com/stage=prod`.
- To use Image Updater, install its controller, replace the placeholder frontend image in `gitops/bootstrap/image-updater.yaml`, and configure the `boutique-git-write` secret before applying the manifest.

### GitHub PAT for Image Updater

Argo CD can read the public repository without credentials. Image Updater needs a [fine-grained GitHub PAT](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens) to push image updates back to Git.

- **Resource owner** — `manubalasree`.
- **Repository access** — Select **Only select repositories** and choose `aks-progressive-delivery`.
- **Repository permissions** — Set **Contents** to **Read and write**. GitHub includes **Metadata: Read** automatically.

Put your GitHub username and the PAT in the `boutique-git-write` Secret in the `argocd` namespace using the `username` and `password` keys. The token holder must be allowed to push to the configured branch (`main` by default). Keep the token out of Git.
