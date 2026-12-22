# k8-playground

A skeletal Kubernetes Platform. Argo CD, Kargo and cert-manager, managed by GitOps.
Runs on AWS (EKS) or locally (kind). No application code lives here.

## Layout

```
.
├── shared/            # Lives forever: ECR, GitHub OIDC role. Apply once.
├── infrastructure/    # AWS: VPC, EKS, Route53, ACM, bastion. Disposable.
├── platform/          # Cloud: installs Argo CD into EKS. connect.sh opens the tunnel.
│   ├── modules/helm/  # Argo CD + root app. Shared by platform/ and local/.
│   └── gitops/        # Everything Argo CD syncs.
│       ├── 1-root/          # Projects + parent apps
│       ├── 2-platform/      # Runs anywhere: cert-manager, Kargo, Kargo projects
│       ├── 2-platform-aws/  # AWS only: ALB controller, ExternalDNS
│       ├── 3-workloads/     # Argo CD apps for workloads
│       ├── apps/            # Workload manifests (kustomize base + overlays)
│       ├── kargo/           # Kargo Projects, Warehouses, Stages
│       └── values/          # Helm values for 2-platform*
└── local/             # Local: kind cluster + the same Argo CD module.
```

Terraform installs Argo CD only. Argo CD installs everything else from `platform/gitops/`.

Sync waves set the order: projects → ALB/DNS/cert-manager → Kargo → Kargo projects.

## Prerequisites

terraform, kubectl, direnv, docker, AWS CLI + Session Manager plugin, gh.

Create `.envrc` (gitignored) in the repo root:

```sh
export AWS_PROFILE=hm-william
export AWS_REGION=eu-central-1
export KUBECONFIG="$(expand_path platform/.kubeconfig)"
```

Create `local/.envrc`:

```sh
source_up
export KUBECONFIG="$(expand_path .kubeconfig)"
```

Run `direnv allow` in both. The folder you are in selects the cluster.

Create `secrets.auto.tfvars` (gitignored) in `platform/` and `local/`:

```hcl
argocd_admin_password_bcrypt = "<htpasswd -nbBC 10 '' PASSWORD | tr -d ':\n'>"
kargo_admin_password_hash    = "<same command, Kargo password>"
kargo_token_signing_key      = "<openssl rand -base64 32>"
```

## Cloud (AWS)

```sh
cd shared         && terraform init && terraform apply   # once, ever
cd infrastructure && terraform init && terraform apply
cd platform       && ./connect.sh                        # new terminal, keep open
cd platform       && terraform init && terraform apply
```

The EKS API is private. `connect.sh` tunnels it to `localhost:8443` via the bastion (SSM).

Apps are public at `https://<name>.subcloudlabs.com` through one shared ALB.
TLS is the ACM wildcard. ExternalDNS writes the records.

## Local (kind)

```sh
cd local && terraform init && terraform apply
```

Skipped locally: ALB controller, ExternalDNS. Ingresses are reported healthy without an address.
Images in private ECR do not pull. Use public images.

## Access

```sh
kubectl -n argocd port-forward svc/argocd-server 8080:443   # https://localhost:8080, user admin
kubectl -n kargo  port-forward svc/kargo-api     8081:443   # https://localhost:8081, password only
```

Use `https://`. Accept the self-signed certificate.
A port-forward dies when its pod restarts. Run it again.

## Kargo

Example pipeline: `podinfo` (`gitops/kargo/podinfo/`).

- Warehouse watches `ghcr.io/stefanprodan/podinfo` for new semver tags.
- Each Stage edits `newTag` in `apps/podinfo/overlays/<stage>`, commits, pushes, syncs Argo CD.
- Argo CD apps for Kargo-managed stages have auto-sync off.

Kargo needs write access to this repo. Once per cluster:

```sh
ssh-keygen -t ed25519 -N "" -f /tmp/kargo-key
gh repo deploy-key add /tmp/kargo-key.pub --allow-write --title kargo \
  --repo williamdunstanmorris/infrastructure-platform-hivemind
kubectl -n podinfo create secret generic git-creds \
  --from-literal=repoURL=git@github.com:williamdunstanmorris/infrastructure-platform-hivemind.git \
  --from-file=sshPrivateKey=/tmp/kargo-key
kubectl -n podinfo label secret git-creds kargo.akuity.io/cred-type=git
rm /tmp/kargo-key*
```

Kargo commits to `main`. Run `git pull` before you push.

## Adding things

- Platform tool: Application in `2-platform/` (or `2-platform-aws/`), values in `values/`.
- Workload: Application in `3-workloads/`. Add its repo and namespace to the `workloads` AppProject.

## Teardown

Cloud. Order matters: the ALB and DNS records must go before the VPC.

```sh
kubectl -n argocd delete application root     # controllers delete ALB + records
aws elbv2 describe-load-balancers --names shared-alb   # repeat until "not found"
cd platform       && terraform destroy
cd infrastructure && terraform destroy
```

Local:

```sh
cd local && terraform destroy
```

`shared/`, the Route53 delegation set and the state bucket are never destroyed.

## Costs

EKS control plane, NAT gateway and ALB bill hourly. Tear down when idle. Local is free.
