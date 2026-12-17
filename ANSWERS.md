# TaskFlow lab answers

## 1. Bridge networking and the reverse proxy

**Why use a user-defined bridge?** Docker attaches only participating containers to this project network. Its embedded DNS resolves service names such as `backend` after container recreation, even when the IP changes. The default bridge lacks automatic service-name lookup. Only Nginx needs a published application port. PostgreSQL, Redis and the API can still communicate over the bridge.

**How does Nginx forward requests?** The browser opens the UI at port 8080. Nginx serves the React build and forwards API and health requests to port 3000 on the backend. Host preserves the requested hostname, X-Real-IP records the peer address, X-Forwarded-For extends the client/proxy chain, and X-Forwarded-Proto records the incoming scheme. These support logging and URL generation. A backend should trust forwarded identity only from its configured proxies.

## 2. Moving an image to a VM

Build each image from its Dockerfile, tag it with the registry, repository and version, and push it. Verify the manifest at the registry. Provision a VM, install Docker and Compose, and allow inbound SSH and web traffic. Configure the guest daemon to reach the lab registry by the host bridge IP. Transfer the Compose definition, schema and private environment file. Pull the versioned images and run Compose detached with the web port set to 80. Check the VM health endpoint, the running image versions and the restricted ports from the host. The guest exposes only Nginx through Docker.

## 3. Terraform provisioning and lifecycle

**How do providers and state work?** The configuration declares the desired network, database volume and four containers. The Docker provider translates Terraform operations into Docker API calls. State associates configuration addresses with actual resource IDs. During planning, Terraform refreshes its view and calculates the changes needed to reach the desired state. The local state can contain credentials and stays outside Git.

**What do the stages do?** Init selects and installs the provider and initializes the backend. Plan previews resource creation, replacement, updates or deletion. Apply executes the approved plan in dependency order and records the results. Destroy removes resources managed in this state and updates the state. In this lab, an unchanged plan exits 0, a frontend label change exercises modification, and teardown removes the six managed resources. Base images are read through data sources and survive teardown.

## 4. Kubernetes fields

| Field | Purpose in TaskFlow |
| --- | --- |
| apiVersion | Selects the API group and version. Deployments use apps/v1 and Services use v1. |
| kind | Identifies the object type, such as Deployment or Service. |
| metadata | Gives the object its name and optional labels and namespace. |
| spec | Describes the desired object configuration. |
| replicas | Tells the Deployment controller to maintain three frontend Pods. |
| selector | The Deployment matches Pods it manages. A selector-based Service independently chooses Pods that receive traffic. |
| template | Describes each managed Pod, including its labels, image, ports and readiness probe. |
| Service type | ClusterIP gives an internal endpoint. NodePort also exposes a port on each node. |
| port | The port clients use on the Service, such as 80 on the frontend. |
| targetPort | The listening port on each backend Pod selected by the Service. |

Deleting a frontend Pod causes its ReplicaSet to start a replacement. The Service continues routing to ready endpoints while the replacement starts.

## 5. Helm releases

Install renders the chart with its values, creates the resources and records revision 1. Upgrade with image.tag=2.0.0 changes the Deployment template, rolls out the new frontend and records revision 2. Rollback to revision 1 reapplies its configuration and records revision 3. History retains the sequence. The page title exposes the release version so each transition can be checked in the served HTML. Uninstall removes the release-managed resources, including this lab chart's database claim.

## 6. Metrics, alerting and dashboards

**What does each tool do?** Prometheus periodically scrapes the backend and exporters, stores timestamped samples, evaluates PromQL and evaluates alert rules. Grafana queries Prometheus and plots the results. Its six panels show request rate, p95 latency, HTTP 5xx rate, CPU, memory and backend scrape health.

**How do these help during an incident?** The request counter measures traffic and errors, histogram buckets estimate latency, and the up series records scrape success. A sustained p95 above 0.5 seconds triggers the latency rule. A failed backend scrape lasting 15 seconds triggers the downtime rule. A pending alert becomes firing after its configured duration. An Alertmanager integration could deliver notifications. The dashboard aligns the incident with traffic and resource usage. When the backend stops, its own counters stop updating, while the independent scrape-health series drops to zero.
