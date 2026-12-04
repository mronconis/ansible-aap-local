# Ansible Automation Platform 2.6.1 — locale (kind + Podman)

Lab locale di **Red Hat AAP 2.6.1** (Automation Controller **4.7.1**) su
[kind](https://kind.sigs.k8s.io/) con runtime **Podman**.

> Setup sperimentale su Kubernetes vanilla: l’AAP Operator è supportato ufficialmente su OpenShift.
> Serve account Red Hat con accesso a `registry.redhat.io`.

## Componenti

| Pezzo | Versione / nota |
|---|---|
| AAP Operator bundle | `platform-operator-bundle:2.6` (canale stable-2.6) |
| Automation Controller | 4.7.1 (via operator 2.6) |
| Platform Gateway | abilitato |
| Automation Hub / EDA | disabilitati di default |
| UI | NodePort → `localhost:30080` |

## Prerequisiti

```bash
podman login registry.redhat.io
```

- Podman ≥ 5, kind ≥ 0.20, `kubectl`, `curl`, `jq`
- Consigliati ~6 CPU / 16 GB RAM (la machine esistente va bene se già dimensionata)
- Su **Apple Silicon**: node kind amd64 + Rosetta (gestito dagli script)

## Quick start

```bash
cp .env.example .env   # opzionale
make destroy           # rimuove eventuali cluster awx/aap precedenti
make all
make status
```

## Molecule (playbook valutazione-perimetro)

Il playbook in AAP viene avviato con un JSON di input passato come extra-vars:

```bash
ansible-playbook playbooks/valutazione-perimetro.yml -e @input.json
```

Molecule replica lo stesso meccanismo (`provisioner.ansible_args: --extra-vars @fixtures/...`).

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
make molecule-test
```

| Scenario | Cosa verifica |
|---|---|
| `valutazione-perimetro` | Path positivo con `-e @snow-input.valid.json` |
| `valutazione-perimetro-invalid` | Fallimento se nel JSON manca `business_service_id` |

## Target Make

| Target | Descrizione |
|---|---|
| `make all` | Setup end-to-end |
| `make check` | Tool + login RH |
| `make podman` | Connection rootful (no restart se running) |
| `make cluster` | Cluster kind `aap` |
| `make olm` | Operator Lifecycle Manager |
| `make secrets` | Pull secret RH |
| `make operator` | AAP Operator bundle 2.6-1 |
| `make deploy` | CR `AnsibleAutomationPlatform` |
| `make wait` / `status` / `password` | Monitoraggio e credenziali |
| `make destroy` | Elimina cluster `aap` (+ legacy `awx`) |

## Config

- `.env` / `.env.example` — `AAP_BUNDLE_TAG=2.6-1`, porte, risorse
- `config/kind-config.yaml`
- `config/aap/ansible-automation-platform.yaml`

Per abilitare Hub serve storage **RWX** e `hub.disabled: false` nel CR.

## Note

- Non esiste un AWX open-source equivalente ad AAP 2.6.1; questo stack usa le immagini Red Hat.
- Su Apple Silicon l’emulazione amd64 è più lenta del nativo.
