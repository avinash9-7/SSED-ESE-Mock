# TaskFlow DevOps practical submission

**Live grade: 100/100.** All 38 strict checks passed. The incident run passed 5/5 checks with the backend-down alert firing.

Open [the written answers](ANSWERS.md) for all six labs. The original assignment and grading script are in README.md and verify.sh. All images, manifests and infrastructure changes belong to the separate TaskFlow-Lab-Submission checkout.

| Lab | Implementation | Recorded output |
| --- | --- | --- |
| 1. Containers and proxy | [Compose](docker-compose.yml), [frontend build](frontend/Dockerfile), [backend build](backend/Dockerfile), [Nginx](frontend/nginx.conf) | [Network and health checks](evidence/lab1-terminal.png), [application screenshot](evidence/lab1-ui.png), [syntax and reload](evidence/nginx.log) |
| 2. Registry and VM | [VM deployment script](scripts/deploy-vm.sh), [verification settings](verify.env) | [Registry and VM terminal](evidence/lab2-terminal.png), [VM screenshot](evidence/lab2-vm-ui.png), [guest firewall](evidence/vm-firewall.log), [pull and deployment](evidence/vm-deploy.log) |
| 3. Infrastructure as code | [Terraform](terraform/main.tf), [workflow](scripts/terraform-lab.sh) | [Terminal screenshot](evidence/lab3-terraform.png), [plan, apply, drift and modification](evidence/terraform.log), [destroy](terraform/destroy.log), [teardown grade](evidence/teardown-verification.json) |
| 4. Kubernetes | [Deployments and Services](k8s/) | [Terminal screenshot](evidence/lab4-kubernetes.png), [rollout](evidence/kubernetes-deploy.log), [pod replacement check TC4.6](evidence/full-verification.log) |
| 5. Helm | [Chart](helm/ssed-makeup/), [release workflow](scripts/helm-lab.sh) | [Revision history screenshot](evidence/lab5-helm.png), [served titles, history and uninstall](evidence/helm-lifecycle.log) |
| 6. Observability | [Monitoring stack](monitoring/compose.yml), [rules](monitoring/alerts.yml), [dashboard](monitoring/dashboards/taskflow.json) | [Grafana during downtime](evidence/lab6-grafana-incident.png), [targets](evidence/targets.json), [firing alert](evidence/incident-alert.json), [incident grade](evidence/incident-verification.json), [restored health](evidence/recovered-health.json) |

## Local endpoints

| Component | Address |
| --- | --- |
| TaskFlow on the host | http://127.0.0.1:8080 |
| TaskFlow on the dedicated VM | http://10.97.0.143 |
| TaskFlow on the Kind node | http://172.20.0.2:30080 |
| Prometheus | http://127.0.0.1:9090 |
| Grafana dashboard | http://127.0.0.1:3002/d/taskflow/taskflow-operations |

Use the local Grafana login from verify.env. Port 8080 avoids the pre-existing project on port 80. Grafana uses 3002 because TC1.7 checks whether *any* process listens on the backend's host port 3000. All monitoring host ports bind to loopback. VM and Kind addresses can change after recreation.

## Recheck this checkout

Run these commands in Bash from the submission folder on this host. The downloaded tools and isolated kubeconfig are local to the working directory. The kubeconfig selects only the taskflow-submission Kind cluster. Keep the private .env, SSH key, kubeconfig and Terraform state on the lab host.

```bash
export PATH="$PWD/.tools:$PATH"
export DOCKER_CONFIG="$PWD/.tools/docker"
export KUBECONFIG="$PWD/.kubeconfig"
source .env
export TF_VAR_db_password="$POSTGRES_PASSWORD" TF_VAR_jwt_secret="$JWT_SECRET"
./verify.sh -c verify.env --suite all --allow-destructive --strict \
  --json evidence/recheck.json --junit evidence/recheck.xml
```

The [full live report](report.json), [JUnit XML](junit.xml) and [console output](evidence/full-verification.log) record the run while Terraform resources existed. The final verify.env selects teardown mode. A recheck in that mode skips TC3.5 by design and verifies the empty state and destroy log in TC3.6. The saved live run covers TC3.5. The Helm sandbox and demo release were uninstalled. The Compose stack, monitoring stack, VM and Lab 4 deployments remain available.

## Reproduce the lab actions

1. On a fresh checkout, copy .env.example to .env and set private values, keeping the password in DATABASE_URL consistent with POSTGRES_PASSWORD. Start the local registry described in README.md if it is absent. Run `docker compose up --build -d`, `docker compose exec frontend nginx -t`, and `docker compose exec frontend nginx -s reload`.
2. Run `docker compose push frontend backend`. Launch a fresh VM with `multipass launch 24.04 --name taskflow-submission-vm --cpus 2 --memory 1536M --disk 6G`. Run `scripts/deploy-vm.sh` to install Docker, configure its registry and firewall, and start the app.
3. Run `scripts/terraform-lab.sh` to review the plan output, apply, test zero drift, apply a label change and destroy the dedicated stack.
4. Create the cluster with `kind create cluster --name taskflow-submission --kubeconfig "$PWD/.kubeconfig"`. Build frontend v2 with `docker build --build-arg RELEASE=2.0.0 -t localhost:5000/taskflow-submission-frontend:2.0.0 frontend` and push that tag. Load the two frontend images and the v1 backend into Kind. For each tag use `docker save --platform linux/amd64 "$image" -o /tmp/taskflow-image.tar` followed by `kind load image-archive --name taskflow-submission /tmp/taskflow-image.tar`. The public PostgreSQL and Redis images are pullable by the node. Create the secret with `kubectl create secret generic taskflow-env --from-env-file=.env`, then run `kubectl apply -f k8s`. Set K8S_SERVICE_URL to the new node address and port 30080 or leave it empty for verification by port-forward.
5. Run `helm lint --strict helm/ssed-makeup` and `scripts/helm-lab.sh` to inspect the served version through install, upgrade and rollback, then uninstall.
6. Run `docker compose -f docker-compose.yml -f monitoring/compose.yml up -d`. Request /health to produce traffic. Stop this project's backend with `docker compose stop backend`, wait for TaskFlowBackendDown to fire, then run Lab 6 with REQUIRE_FIRING_ALERT=true in a copy of verify.env. Restore it with `docker compose start backend` and check /health. The captured incident and recovery are linked above.
