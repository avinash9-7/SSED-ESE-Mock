#!/usr/bin/env bash
# Run from the repository root against the dedicated, freshly launched lab VM.
set -euo pipefail
vm=taskflow-submission-vm
vm_ip=$(multipass info "$vm" --format json | jq -r --arg vm "$vm" '.info[$vm].ipv4[0]')
host_ip=$(ip route get "$vm_ip" | awk '{for(i=1;i<NF;i++) if($i=="src") print $(i+1)}')
mkdir -p .lab-ssh
[[ -f .lab-ssh/id ]] || ssh-keygen -q -t ed25519 -N '' -f .lab-ssh/id
multipass transfer .lab-ssh/id.pub "$vm":/tmp/submission.pub
multipass exec "$vm" -- bash -ec 'grep -qxF "$(cat /tmp/submission.pub)" ~/.ssh/authorized_keys || cat /tmp/submission.pub >> ~/.ssh/authorized_keys'
multipass exec "$vm" -- sudo bash -es -- "$host_ip" <<'GUEST'
set -eu
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y docker.io docker-compose-v2 ufw
mkdir -p /etc/docker
printf '{"insecure-registries":["%s:5000"]}\n' "$1" >/etc/docker/daemon.json
systemctl restart docker
usermod -aG docker ubuntu
ufw default deny incoming
ufw allow OpenSSH
ufw allow 80/tcp
ufw --force enable
GUEST
multipass exec "$vm" -- mkdir -p submission/backend/db
multipass transfer docker-compose.yml .env "$vm":submission/
multipass transfer backend/db/init.sql "$vm":submission/backend/db/
multipass exec "$vm" -- bash -ec 'cd submission; export REGISTRY="$1:5000" WEB_BIND=0.0.0.0 WEB_PORT=80; docker compose pull; docker compose up -d --no-build; docker compose ps' -- "$host_ip"
sed -i -E "s@^VM_PUBLIC_IP=.*@VM_PUBLIC_IP=\"$vm_ip\"@; s@^VM_SSH_KEY=.*@VM_SSH_KEY=\"\$PWD/.lab-ssh/id\"@" verify.env
curl --retry 15 --retry-all-errors -fsS "http://$vm_ip/health"
