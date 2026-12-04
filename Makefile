# Ansible Automation Platform 2.6.1 — setup locale con kind + Podman
# Uso: make all

SHELL := /bin/bash
.DEFAULT_GOAL := help
.PHONY: help all check podman cluster olm secrets operator-sdk operator deploy wait status password destroy podman-reset clean molecule molecule-invalid molecule-test

SCRIPTS := scripts
export KIND_EXPERIMENTAL_PROVIDER ?= podman

help: ## Mostra questo help
	@awk 'BEGIN {FS = ":.*##"; printf "\nTargets:\n"} /^[a-zA-Z0-9_-]+:.*?##/ { printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)
	@printf "\nFlusso:\n"
	@printf "  1. podman login registry.redhat.io\n"
	@printf "  2. make all\n\n"

all: check podman cluster olm secrets operator-sdk operator deploy wait status ## Setup completo AAP 2.6.1

check: ## Verifica binari e login registry.redhat.io
	@$(SCRIPTS)/check-prereqs.sh

podman: ## Usa/avvia Podman machine rootful (non riavvia se già running)
	@$(SCRIPTS)/setup-podman.sh

cluster: ## Crea il cluster kind (provider=podman, amd64 su Apple Silicon)
	@$(SCRIPTS)/create-cluster.sh

olm: ## Installa Operator Lifecycle Manager
	@$(SCRIPTS)/install-olm.sh

secrets: ## Crea pull secret Red Hat nel cluster
	@$(SCRIPTS)/create-pull-secrets.sh

operator-sdk: ## Scarica operator-sdk in .bin/
	@$(SCRIPTS)/install-operator-sdk.sh

operator: ## Installa AAP Operator (bundle 2.6)
	@$(SCRIPTS)/install-operator.sh

deploy: ## Applica il CR AnsibleAutomationPlatform
	@$(SCRIPTS)/deploy-aap.sh

wait: ## Attende che AAP sia Ready
	@$(SCRIPTS)/wait-for-aap.sh

status: ## Mostra stato, URL e password admin
	@$(SCRIPTS)/status.sh

password: ## Stampa solo la password admin
	@source $(SCRIPTS)/load-env.sh && \
	SECRET=$$(kubectl -n "$${NAMESPACE}" get secrets -o name 2>/dev/null | grep -i admin-password | head -1 | cut -d/ -f2) && \
	kubectl -n "$${NAMESPACE}" get secret "$${SECRET}" -o jsonpath='{.data.password}' | base64 --decode && echo

destroy: ## Elimina i cluster kind aap (e legacy awx)
	@$(SCRIPTS)/destroy.sh

podman-reset: ## Ferma e rimuove la Podman machine di default
	@podman machine stop podman-machine-default || true
	@podman machine rm -f podman-machine-default || true
	@echo "Podman machine rimossa"

clean: destroy ## destroy + rimozione .bin
	@rm -rf .bin
	@echo "Pulizia locale completata"

MOLECULE ?= $(shell if [ -x .venv/bin/molecule ]; then echo .venv/bin/molecule; else echo molecule; fi)

molecule: ## Molecule — path positivo valutazione-perimetro
	@$(MOLECULE) test -s valutazione-perimetro

molecule-invalid: ## Molecule — path negativo (business_service_id mancante)
	@$(MOLECULE) test -s valutazione-perimetro-invalid

molecule-inventory: ## Molecule — inventory da tasks/build-inventory.yml
	@$(MOLECULE) test -s build-inventory

molecule-test: molecule molecule-invalid molecule-inventory ## Esegue tutti gli scenario Molecule
