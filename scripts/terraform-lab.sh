#!/usr/bin/env bash
set -euo pipefail
source .env
export TF_VAR_db_password="$POSTGRES_PASSWORD" TF_VAR_jwt_secret="$JWT_SECRET"
tf() { terraform -chdir=terraform "$@"; }
tf init -input=false
tf plan -out=initial.tfplan
tf apply initial.tfplan
tf output
tf state list
tf plan -detailed-exitcode -input=false
echo 'Unchanged plan exit code 0'
curl --retry 20 --retry-all-errors -fsS "$(tf output -raw app_url)/health"
tf plan -var=revision=two -out=revision.tfplan
tf apply revision.tfplan
tf destroy -var=revision=two -auto-approve -no-color | tee terraform/destroy.log
sed -i 's/^TF_EXPECT_DESTROYED=false/TF_EXPECT_DESTROYED=true/' verify.env
