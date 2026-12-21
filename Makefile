SHELL := /usr/bin/env bash
export PROJECT ?= aws-multiaz-linux-web-platform
export REGION  ?= eu-central-1
LAB_DIR := terraform/20-lab
SESSION_HOURS ?= 4
PERSIST_DIR := terraform/10-persistent
STATE_BUCKET = $(shell terraform -chdir=terraform/00-bootstrap output -raw state_bucket 2>/dev/null)
LAB_BACKEND = -backend-config="bucket=$(STATE_BUCKET)" -backend-config="key=20-lab/terraform.tfstate" -backend-config="region=$(REGION)" -backend-config="encrypt=true" -backend-config="use_lockfile=true"
BACKEND_ARGS = -backend-config="bucket=$(STATE_BUCKET)" -backend-config="key=10-persistent/terraform.tfstate" -backend-config="region=$(REGION)" -backend-config="encrypt=true" -backend-config="use_lockfile=true"
.DEFAULT_GOAL := help

.PHONY: help fmt validate lint bootstrap persistent-init persistent-plan persistent-apply up down evidence verify-clean

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "} {printf "  %-14s %s\n", $$1, $$2}'

fmt: ## Format all Terraform
	terraform fmt -recursive terraform

validate: ## terraform validate for every stack (no backend, no AWS calls)
	@for d in terraform/*/; do echo "== $$d"; terraform -chdir="$$d" init -backend=false -input=false >/dev/null && terraform -chdir="$$d" validate || exit 1; done

lint: ## tflint and shellcheck
	tflint --init && tflint --recursive
	shellcheck scripts/*.sh

bootstrap: ## One-time: create state bucket, budget and GitHub OIDC role (local state)
	terraform -chdir=terraform/00-bootstrap init
	terraform -chdir=terraform/00-bootstrap apply

persistent-init: ## Init the persistent stack on the S3 backend
	@test -n "$(STATE_BUCKET)" || { echo "Run make bootstrap first"; exit 1; }
	terraform -chdir=$(PERSIST_DIR) init $(BACKEND_ARGS)

persistent-plan: persistent-init ## Show what the persistent stack would change
	terraform -chdir=$(PERSIST_DIR) plan

persistent-apply: persistent-init ## Apply the persistent stack (asks for confirmation)
	terraform -chdir=$(PERSIST_DIR) apply

up: ## Create the lab stack (shows the plan, asks before applying)
	@test -d $(LAB_DIR) || { echo "$(LAB_DIR) does not exist yet"; exit 1; }
	@test -n "$(STATE_BUCKET)" || { echo "Run make bootstrap first"; exit 1; }
	terraform -chdir=$(LAB_DIR) init -input=false $(LAB_BACKEND)
	terraform -chdir=$(LAB_DIR) plan -out=tfplan -var="expires_at=$$(date -u -d '+$(SESSION_HOURS) hours' +%Y-%m-%dT%H:%M:%SZ)"
	@read -r -p "Apply this plan? [y/N] " a; [ "$$a" = "y" ]
	terraform -chdir=$(LAB_DIR) apply tfplan
	@echo "Lab is up. It is planned to end in $(SESSION_HOURS) hours. Run: make down"

down: ## Destroy the lab stack, then prove nothing billable is left
	@test -d $(LAB_DIR) || { echo "$(LAB_DIR) does not exist yet"; exit 1; }
	@test -n "$(STATE_BUCKET)" || { echo "Run make bootstrap first"; exit 1; }
	terraform -chdir=$(LAB_DIR) init -input=false $(LAB_BACKEND)
	terraform -chdir=$(LAB_DIR) destroy
	$(MAKE) verify-clean

evidence: ## Save timestamped command output to evidence/<date>/
	bash scripts/capture-evidence.sh

verify-clean: ## Fail if any lab resource is still alive in AWS
	bash scripts/verify-clean.sh
