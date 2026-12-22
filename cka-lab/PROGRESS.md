# CKA study progress and handoff

Context for a new Claude session. Read this, `README.md` and `EXERCISES.md` before helping.
Last updated: 2026-12-22.

## Goal

Pass the CKA in a few months, studying only what the exam needs. Practise on this lab.

## How to help (agreed rules)

- **Don't give answers to exercises.** Hints give a direction, not commands. Full commands only when
  asked, or for setup that isn't the point of the task (for example connecting to a node).
- **Check work by asking for output.** Claude can't run `aws` or `kubectl` (blocked in settings, on
  purpose). Give read-only commands to run, then mark each requirement pass or fail without the fix.
- **Explain from the basics.** Plain language, why things exist, and what matters for the exam.
- Don't push the user to switch tools. AWS vs a local VM (Multipass/UTM) was weighed: it makes no
  difference to the exam result, so the user stays on AWS.

## Exam facts (checked against official pages, December 2026)

- Kubernetes v1.37. 2 hours, 15-20 hands-on tasks, pass mark 66%, one retake.
- Two killer.sh simulator sessions included (not with CKA-SINGLE). Save them for the final weeks.
- Each task names a host: `ssh` to it, `sudo -i` for root. Hosts have `kubectl`, the `k` alias,
  Bash completion, `yq`, `curl`.
- Allowed sites: kubernetes.io/docs, kubernetes.io/blog, helm.sh/docs, gateway-api.sigs.k8s.io.
- Weights: Troubleshooting 30%, Cluster architecture 25%, Services and networking 20%,
  Workloads and scheduling 15%, Storage 10%. Syllabus: github.com/cncf/curriculum (cka/).
- Never use "real exam question" dumps: sharing exam content breaks the exam agreement.

## Study resources (chosen)

1. bmuschko/cka-crash-course: main course, 29 exercises with solutions.
2. theplatformlab/CKA-Certified-Kubernetes-Administrator: 34 exercises, 2 timed mock exams.
3. sailor-sh/CK-X: timed, auto-graded simulator; good for speed, easier than the real thing.

Skip Kubernetes the Hard Way until after the exam: it avoids kubeadm, which the exam uses.

## The lab

- `cka-lab/` is its own Terraform root and state (`cka-lab/tf-state.json`), with its own VPC
  `10.0.0.0/24`. `terraform destroy` there only touches the lab. Cost about $0.12/hour.
- 1 control plane + 2 workers, Ubuntu 24.04, kubeadm 1.36 (one below the exam, to practise upgrades).
  Access is SSM only: it starts in `sh` (dash, no history or arrow keys), so run `sudo -i` first.
- PR #1 (`feat/cka-lab`) holds the lab. Reviewed; the README now has goals without commands.

## Progress

- **Task 1 (build a cluster):** in progress. `kubeadm init` done on `cka-cp-1` (10.0.0.85); both
  workers joined after a `kubeadm reset`. All nodes `NotReady` because there's no CNI yet.
  **Next:** check `podSubnet`, install Calico v3.33.1 from the manifest, then prove Pods on different
  workers can reach each other. The lab may have been destroyed since; if so, start task 1 again.
- Lessons so far: `kubeadm join` needs `host:port`, a token and a CA hash (`kubeadm token create
  --print-join-command` on the control plane); re-running `kubeadm init` makes a new CA, so old
  kubeconfigs fail with x509 errors and workers need `kubeadm reset`; `apt` can't find kubeadm until
  the pkgs.k8s.io key and repo are added.
- Concepts covered: systemd, cgroups and the systemd cgroup driver, kubelet → containerd → runc,
  `crictl`/`ctr`/`runc`, `apt` vs `dpkg`, `sudo` vs `sudo -i`, `iproute2` vs `net-tools`,
  rebasing shared branches.

## Open (offered, not done)

- `check.sh`: run on `cka-cp-1` to mark a task PASS/FAIL per requirement without showing answers.
- Install `etcdutl` matching the cluster's etcd (task 4 needs it; Ubuntu's `etcdctl` is 3.4).
- Make `preinstall_packages = false` truly bare (it still sets swap, modules and sysctls).
- SSH between nodes, to match the exam.
- A script that plants a random troubleshooting fault without saying which.

## Caution for the other computer

The first computer has uncommitted changes on `main` in `infrastructure/` (an RDS module, ECR removed).
They are not in git. Don't run `terraform apply` in `infrastructure/` from another computer without
checking that state first, or it may plan to destroy the database.
