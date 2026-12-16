# terraform-ansible-pipeline

[![ci](https://github.com/konsbour/terraform-ansible-pipeline/actions/workflows/ci.yml/badge.svg)](https://github.com/konsbour/terraform-ansible-pipeline/actions/workflows/ci.yml)

**Terraform builds the servers, Ansible configures them.** Terraform creates Linux servers (Docker containers with SSH), an SSH key pair and the Ansible inventory; then the roles from [ansible-patching](https://github.com/konsbour/ansible-patching) patch the OS, install Java 17, upgrade it to Java 21 and verify the result. CI runs the whole flow on every push.

## Provisioning vs configuration

| | Terraform | Ansible |
|---|---|---|
| Job here | Create servers, network, SSH key, inventory file | Patch packages, install and upgrade Java, verify |
| Model | Declarative: desired state + **state file**; `plan` shows the diff | Procedural tasks, idempotent modules; no state file |
| Good at | Creating and destroying infrastructure, dependencies between resources | Changing what runs *inside* servers, rolling updates, ordering |
| Hand-off | Writes `inventory/hosts.ini` from the resources it created | Reads that inventory |

## Flow

```mermaid
flowchart LR
    subgraph Terraform
      K[tls_private_key<br/>ED25519 key pair] --> F[local_sensitive_file<br/>.ssh/id_ed25519]
      I[docker_image<br/>Ubuntu 24.04 + sshd + python] --> C[docker_container x N<br/>SSH on 2221, 2222, ...]
      K --> C
      C --> INV[local_file<br/>inventory/hosts.ini]
    end
    subgraph Ansible
      P[patch.yml<br/>OS patching] --> J17[java-upgrade.yml<br/>Java 17] --> J21[java-upgrade.yml<br/>17 -> 21] --> V[verify.yml]
    end
    INV --> P
```

## Run it

Requirements: Docker, Terraform 1.7+, Ansible (`pip install ansible-core`). No Docker locally? Use GitHub Codespaces.

```bash
bash scripts/run-pipeline.sh          # clones ansible-patching, applies Terraform, runs the playbooks
terraform -chdir=terraform output     # server names, ports, an ssh example
terraform -chdir=terraform destroy    # removes containers, network, key and inventory
```

The generated inventory looks like this:

```ini
[lab_server]
lab-server-1 ansible_host=127.0.0.1 ansible_port=2221
lab-server-2 ansible_host=127.0.0.1 ansible_port=2222

[lab_server:vars]
ansible_user=ansible
ansible_ssh_private_key_file=/.../.ssh/id_ed25519
```

`-var server_count=4` gives four servers; the inventory follows automatically.

## Files

| Path | What it is |
|---|---|
| [`terraform/main.tf`](terraform/main.tf) | Key pair, image build, network, containers, inventory |
| [`terraform/inventory.tftpl`](terraform/inventory.tftpl) | Template for the Ansible inventory (`templatefile`) |
| [`terraform/tests/plan.tftest.hcl`](terraform/tests/plan.tftest.hcl) | Unit tests with mocked providers: one container and one port per server, inventory content, input validation |
| [`server-image/`](server-image) | Dockerfile and entrypoint of the "server": key-only SSH, passwordless sudo for the `ansible` user |
| [`playbooks/verify.yml`](playbooks/verify.yml) | Asserts every server runs Temurin 21 |
| [`scripts/run-pipeline.sh`](scripts/run-pipeline.sh) | The whole flow, step by step |

## CI

| Job | What it proves |
|---|---|
| `static` | `terraform fmt`, `validate`, `test`, `tflint`, `shellcheck`, `ansible-lint` |
| `pipeline` | On a real runner: Terraform creates two servers, Ansible patches them, installs Java 17 from the Adoptium repository, upgrades to 21, and `verify.yml` confirms it; then `terraform destroy` |

Containers stand in for VMs so the lab is free and fast. Pointing the same Ansible step at real servers only needs a different inventory, for example one generated from the outputs of [aws-terraform-modules](https://github.com/konsbour/aws-terraform-modules).
