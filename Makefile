SHELL := /usr/bin/env bash
export PROJECT ?= aws-multiaz-linux-web-platform
export REGION  ?= eu-central-1
LAB_DIR := terraform/20-lab
.DEFAULT_GOAL := help

.PHONY: help fmt validate lint bootstrap up down evidence verify-clean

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

up: ## Create the lab stack (shows the plan, asks before applying)
	@test -d $(LAB_DIR) || { echo "$(LAB_DIR) does not exist yet"; exit 1; }
	terraform -chdir=$(LAB_DIR) init -input=false
	terraform -chdir=$(LAB_DIR) plan -out=tfplan
	@read -r -p "Apply this plan? [y/N] " a; [ "$$a" = "y" ]
	terraform -chdir=$(LAB_DIR) apply tfplan

down: ## Destroy the lab stack, then prove nothing billable is left
	@test -d $(LAB_DIR) || { echo "$(LAB_DIR) does not exist yet"; exit 1; }
	terraform -chdir=$(LAB_DIR) destroy
	$(MAKE) verify-clean

evidence: ## Save timestamped command output to evidence/<date>/
	bash scripts/capture-evidence.sh

verify-clean: ## Fail if any lab resource is still alive in AWS
	bash scripts/verify-clean.sh
