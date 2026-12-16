#!/usr/bin/env bash
# Provision with Terraform, then configure with Ansible:
#   1. terraform apply           -> servers, SSH key, inventory
#   2. patch.yml                 -> OS patching on every server
#   3. java-upgrade.yml (17)     -> install Java 17
#   4. java-upgrade.yml (21)     -> major upgrade 17 -> 21 with rollback protection
#   5. verify.yml                -> every server runs Temurin 21
set -euo pipefail
cd "$(dirname "$0")/.."

step() { printf '\n=== %s ===\n' "$1"; }

if [[ ! -d ansible-patching ]]; then
  step "Fetching the Ansible roles (konsbour/ansible-patching)"
  git clone --depth 1 https://github.com/konsbour/ansible-patching.git
fi

step "Terraform: create servers, SSH key and inventory"
terraform -chdir=terraform init -input=false
terraform -chdir=terraform apply -auto-approve -input=false

step "Wait until every server accepts SSH"
ansible all -m ansible.builtin.wait_for_connection -a "timeout=90"

group=lab_server
step "Ansible: OS patching (no reboot inside containers)"
ansible-playbook ansible-patching/playbooks/patch.yml -e target="$group" -e os_patching_allow_reboot=false

step "Ansible: install Java 17"
ansible-playbook ansible-patching/playbooks/java-upgrade.yml -e target="$group" -e java_target_major=17

step "Ansible: major upgrade Java 17 -> 21"
ansible-playbook ansible-patching/playbooks/java-upgrade.yml -e target="$group" -e java_target_major=21

step "Verify"
ansible-playbook playbooks/verify.yml -e target="$group" -e expected_java=21

step "Done. Remove everything with: terraform -chdir=terraform destroy"
