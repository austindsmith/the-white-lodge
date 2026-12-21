set shell := ["bash", "-euo", "pipefail", "-c"]

# List the supported entry points. The default never changes infrastructure.
default:
    @just --list

# Render every active production Flux path; no credentials or cluster needed.
validate:
    uv run --locked python scripts/databases.py --check
    uv run --locked python scripts/lodge.py validate

# Generate publishable reference docs from the actual production manifests.
docs:
    uv run --locked python scripts/databases.py
    uv run --locked python scripts/lodge.py docs

databases:
    uv run --locked python scripts/databases.py

databases-check:
    uv run --locked python scripts/databases.py --check

docs-check:
    uv run --locked python scripts/lodge.py docs --check

# Read cluster health and backup coverage into an ignored local report.
doctor:
    uv run --locked python scripts/lodge.py doctor

# Copy only the publishable docs into an existing Astro/Starlight checkout.
docs-export destination="../the-docs-lodge/src/content/docs":
    uv run --locked python scripts/lodge.py export {{quote(destination)}}

test:
    uv run --locked --group dev pytest -q

ansible-deps:
    cd ansible && ansible-galaxy install -r requirements.yml

ansible-check:
    cd ansible && ansible-playbook playbooks/site.yml --syntax-check

host-health:
    cd ansible && ansible-playbook playbooks/health.yml

# Plan one explicit module. No aggregate apply or implicit backend migration.
tf-plan module:
    uv run --locked python scripts/lodge.py tf-plan {{quote(module)}}

status:
    flux get kustomizations -A
    flux get helmreleases -A

# Reconcile one named Flux Kustomization after its Git change is pushed.
reconcile name:
    flux reconcile kustomization {{quote(name)}} --with-source --timeout=10m
