#!/usr/bin/env bash
set -euo pipefail
ns=taskflow-submission-release
chart=helm/ssed-makeup
release=ssed-release
live_version() {
  kubectl -n "$ns" exec deploy/ssed-frontend -- wget -qO- http://127.0.0.1/ | grep -oE '<title>[^<]+</title>'
}
helm install "$release" "$chart" --create-namespace -n "$ns" --wait --timeout 3m
live_version
helm upgrade "$release" "$chart" -n "$ns" --set-string image.tag=2.0.0 --wait --timeout 3m
live_version
echo 'Simulated release defect: revert the visible version change.'
helm rollback "$release" 1 -n "$ns" --wait --timeout 3m
live_version
helm history "$release" -n "$ns"
helm uninstall "$release" -n "$ns" --wait
kubectl -n "$ns" get deployments,pods,services
