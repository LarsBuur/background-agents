#!/usr/bin/env bash
# Deploy agents.dreamplan.io. Runs every step in order and stops at the first failure.
#
#   scripts/deploy-dreamplan.sh                 # backup, infra, workers, web
#   scripts/deploy-dreamplan.sh workers web     # only the named steps
#
# backup   export the D1 database to ~/dreamplan-backups
# infra    terraform apply (Modal, queues, storage, Vercel project); asks before applying
# workers  D1 migrations, control plane and GitHub bot
# web      build and deploy the Vercel web app
#
# Reads terraform/environments/dreamplan/terraform.tfvars and deploy.env, both gitignored.

set -euo pipefail
cd "$(dirname "$0")/.."

TF_DIR=terraform/environments/dreamplan
VERCEL_CLI=(npx --yes vercel@69.11.1)

fail() {
  echo "Error: $*" >&2
  exit 1
}

tfvar() {
  sed -nE "s/^$1[[:space:]]*=[[:space:]]*\"(.*)\".*/\1/p" "$TF_DIR/terraform.tfvars"
}

step_backup() {
  local dir="$HOME/dreamplan-backups"
  local file
  file="$dir/d1-$(date +%Y%m%d-%H%M%S).sql"
  mkdir -p "$dir"
  chmod 700 "$dir"
  npx wrangler d1 export open-inspect-dreamplan --remote --output "$file"
  [ -s "$file" ] || fail "the D1 backup is empty"
  chmod 600 "$file"
  echo "Backup: $file"
}

step_infra() {
  terraform -chdir="$TF_DIR" init -input=false -backend-config=backend.tfvars -compact-warnings
  terraform -chdir="$TF_DIR" apply -compact-warnings
}

step_workers() {
  node --env-file=deploy.env scripts/cloudflare-deploy/deploy.mjs
}

step_web() {
  local VERCEL_TOKEN VERCEL_ORG_ID VERCEL_PROJECT_ID
  VERCEL_TOKEN=$(tfvar vercel_api_token)
  VERCEL_ORG_ID=$(tfvar vercel_team_id)
  VERCEL_PROJECT_ID=$(terraform -chdir="$TF_DIR" output -raw web_app_project_id)
  export VERCEL_TOKEN VERCEL_ORG_ID VERCEL_PROJECT_ID
  # Never upload a previous build.
  rm -rf .vercel/output
  "${VERCEL_CLI[@]}" pull --yes --environment=production
  "${VERCEL_CLI[@]}" build --prod
  "${VERCEL_CLI[@]}" deploy --prebuilt --prod
}

[ "$(node -p 'process.versions.node.split(".")[0]')" = "$(cat .nvmrc)" ] ||
  fail "use Node $(cat .nvmrc) (nvm use)"
[ -f "$TF_DIR/terraform.tfvars" ] || fail "$TF_DIR/terraform.tfvars is missing"
[ -f deploy.env ] || fail "deploy.env is missing; see scripts/cloudflare-deploy/deploy.env.example"

CLOUDFLARE_API_TOKEN=$(tfvar cloudflare_api_token)
CLOUDFLARE_ACCOUNT_ID=$(tfvar cloudflare_account_id)
export CLOUDFLARE_API_TOKEN CLOUDFLARE_ACCOUNT_ID

steps=("$@")
[ ${#steps[@]} -gt 0 ] || steps=(backup infra workers web)
for step in "${steps[@]}"; do
  case "$step" in
    backup | infra | workers | web) ;;
    *) fail "unknown step '$step' (backup, infra, workers, web)" ;;
  esac
done
for step in "${steps[@]}"; do
  echo "=== $step ==="
  "step_$step"
done
echo "Done: ${steps[*]}"
