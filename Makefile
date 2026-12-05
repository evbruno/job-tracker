# Job Tracker: run the Phoenix app locally or build and deploy its container.
#
#   make run                    # Phoenix server on :$(PORT)
#   make docker-build           # image for $(PLATFORM), loaded locally
#   make deploy                 # deploy with Kamal

APP        := job-tracker
IMAGE      ?= job-tracker
REGISTRY   ?= docker.io/educhaos
PLATFORM   ?= linux/arm64
BUILDER    ?= arm-builder
PORT       ?= 4000
DB_DIR     ?= $(CURDIR)/db_data
API_TOKEN  ?=
PG_CONTAINER ?= infrastructure-postgres
BRANCH_PG_CONTAINER ?= postgres
PG_DATABASE  ?= jobtracker
PG_BACKUP_USER ?= jobtracker_backup
PG_RESTORE_USER ?= jobtracker
PG_ADMIN_USER ?= postgres
CURRENT_BRANCH := $(shell git branch --show-current | tr '/[:upper:]' '-[:lower:]' | sed 's/[^a-z0-9_-]/-/g')
BRANCH_DATABASE := jobtracker-dev-$(CURRENT_BRANCH)
BRANCH_DATABASE_URL := postgres://postgres:postgres@127.0.0.1:5432/$(BRANCH_DATABASE)
BACKUP_DIR ?= /pg-data-bkp
RESTORE_DB ?= jobtracker-staging

# recursive (=) so TAG, defined further down, is picked up
IMAGE_REF   = $(REGISTRY)/$(IMAGE):$(TAG)

GO     ?= go
DOCKER ?= docker

# Provenance stamped into the image (see `make inspect`)
GIT_SHA    := $(shell git rev-parse --short=10 HEAD 2>/dev/null || echo unknown)
GIT_DIRTY  := $(shell test -n "$$(git status --porcelain 2>/dev/null)" && echo -dirty)
GIT_REV    := $(GIT_SHA)$(GIT_DIRTY)
BUILD_DATE := $(shell date -u +%Y-%m-%dT%H:%M:%SZ)
TAG        ?= $(GIT_SHA)

# served by GET /api/version
VERSION_PKG := github.com/evbruno/ex_wallet_api/internal/version
LDFLAGS      = -s -w -X $(VERSION_PKG).Revision=$(GIT_REV) -X $(VERSION_PKG).BuildDate=$(BUILD_DATE)

LABELS = --label "org.opencontainers.image.title=$(IMAGE)" \
	--label "org.opencontainers.image.version=$(TAG)" \
	--label "org.opencontainers.image.revision=$(GIT_REV)" \
	--label "org.opencontainers.image.created=$(BUILD_DATE)"

# $(1) is the output flag: --load (local image) or --push (registry).
# The Go build cross-compiles natively ($$BUILDPLATFORM), so no QEMU slowness here.
define docker_build
	$(DOCKER) buildx build \
		--builder $(BUILDER) \
		--platform $(PLATFORM) \
		--tag $(IMAGE_REF) \
		$(LABELS) \
		--build-arg GIT_REV=$(GIT_REV) \
		--build-arg BUILD_DATE=$(BUILD_DATE) \
		$(1) \
		.
endef


.DEFAULT_GOAL := docker-build


# ---------------------------------------------------------------------------
# Local development
# ---------------------------------------------------------------------------

.PHONY: run
run: ## Run the Phoenix development server on :$(PORT)
	PORT=$(PORT) mix phx.server


.PHONY: start-local-server
start-local-server:
	PORT=$(PORT) DATABASE_URL='postgres://postgres:postgres@127.0.0.1:5432/track_my_job_ex_dev' \
        iex -S mix phx.server

.PHONY: start-staging-server
start-staging-server: ## Start Phoenix in IEx using the local staging database
	PORT=$(PORT) DATABASE_URL='postgres://postgres:postgres@127.0.0.1:5432/jobtracker-staging' \
		iex -S mix phx.server

.PHONY: db-create-branch
db-create-branch: ## Create jobtracker-dev-<current-branch> in the local PostgreSQL container
	@set -eu; \
	exists=$$($(DOCKER) exec "$(BRANCH_PG_CONTAINER)" psql \
		-U "$(PG_ADMIN_USER)" -d postgres -tAc \
		"SELECT 1 FROM pg_database WHERE datname = '$(BRANCH_DATABASE)'" ); \
	if [ "$$exists" != "1" ]; then \
		$(DOCKER) exec "$(BRANCH_PG_CONTAINER)" createdb \
			-U "$(PG_ADMIN_USER)" -O "$(PG_RESTORE_USER)" "$(BRANCH_DATABASE)"; \
	fi; \
	echo "Branch database: $(BRANCH_DATABASE)"

.PHONY: db-seed-branch
db-seed-branch: ## Migrate and seed the current branch's development database
	DATABASE_URL='$(BRANCH_DATABASE_URL)' mix ecto.migrate
	DATABASE_URL='$(BRANCH_DATABASE_URL)' mix run priv/repo/seeds.exs

.PHONY: start-branch-server
start-branch-server: ## Start Phoenix on PORT using the current branch's database
	PORT=$(PORT) DATABASE_URL='$(BRANCH_DATABASE_URL)' mix phx.server

# ---------------------------------------------------------------------------
# Docker
# ---------------------------------------------------------------------------

.PHONY: builder
builder: ## Create the buildx builder if it is missing
	@$(DOCKER) buildx inspect $(BUILDER) >/dev/null 2>&1 || \
		$(DOCKER) buildx create --name $(BUILDER) --driver docker-container --bootstrap

.PHONY: docker-build
docker-build: builder ## Build the image (PLATFORM, default linux/arm64) and load it locally
	$(call docker_build,--load)


.PHONY: docker-push
docker-push: docker-build
	@$(DOCKER) push $(IMAGE_REF)
	@echo "pushed $(IMAGE_REF)"

# ---------------------------------------------------------------------------
# Deploy
# ---------------------------------------------------------------------------

.PHONY: deploy
deploy:
	set -a && . .kamal/secrets && set +a && kamal deploy --version=$(TAG) --skip-push

.PHONY: setup status logs
setup:
	set -a && . .kamal/secrets && set +a && kamal setup

status:
	set -a && . .kamal/secrets && set +a && kamal details

logs:
	set -a && . .kamal/secrets && set +a && kamal app logs -f


# ---------------------------------------------------------------------------
# PostgreSQL backup and restore
# ---------------------------------------------------------------------------

.PHONY: db-backup
db-backup: ## Dump PostgreSQL to BACKUP_DIR using the read-only backup role
	@set -eu; \
	umask 077; \
	mkdir -p "$(BACKUP_DIR)"; \
	backup="$(BACKUP_DIR)/$(PG_DATABASE)-$$(date -u +%Y%m%dT%H%M%SZ).dump"; \
	tmp="$$backup.partial"; \
	trap 'rm -f "$$tmp"' EXIT HUP INT TERM; \
	$(DOCKER) exec "$(PG_CONTAINER)" pg_dump \
		-U "$(PG_BACKUP_USER)" -d "$(PG_DATABASE)" -Fc > "$$tmp"; \
	$(DOCKER) exec -i "$(PG_CONTAINER)" pg_restore --list < "$$tmp" >/dev/null; \
	chmod 600 "$$tmp"; \
	mv "$$tmp" "$$backup"; \
	trap - EXIT HUP INT TERM; \
	echo "Backup created: $$backup"

.PHONY: db-restore
db-restore: ## Replace RESTORE_DB with DUMP (defaults to jobtracker-staging)
	@test -n "$(DUMP)" || (echo "Usage: make db-restore DUMP=/path/to/backup.dump [RESTORE_DB=jobtracker-staging]" >&2; exit 2)
	@test -r "$(DUMP)" || (echo "Cannot read dump: $(DUMP)" >&2; exit 2)
	$(DOCKER) exec -i "$(PG_CONTAINER)" pg_restore --list < "$(DUMP)" >/dev/null
	@set -eu; \
	role_exists=$$($(DOCKER) exec "$(PG_CONTAINER)" psql \
		-U "$(PG_ADMIN_USER)" -d postgres -tAc \
		"SELECT 1 FROM pg_roles WHERE rolname = '$(PG_RESTORE_USER)'"); \
	if [ "$$role_exists" != "1" ]; then \
		$(DOCKER) exec "$(PG_CONTAINER)" createuser \
			--login -U "$(PG_ADMIN_USER)" "$(PG_RESTORE_USER)"; \
	fi
	$(DOCKER) exec "$(PG_CONTAINER)" psql \
		-U "$(PG_ADMIN_USER)" -d postgres \
		-c "ALTER ROLE \"$(PG_RESTORE_USER)\" LOGIN"
	$(DOCKER) exec "$(PG_CONTAINER)" dropdb \
		--if-exists -U "$(PG_ADMIN_USER)" "$(RESTORE_DB)"
	$(DOCKER) exec "$(PG_CONTAINER)" createdb \
		-U "$(PG_ADMIN_USER)" -O "$(PG_RESTORE_USER)" "$(RESTORE_DB)"
	$(DOCKER) exec -i "$(PG_CONTAINER)" pg_restore \
		-U "$(PG_RESTORE_USER)" -d "$(RESTORE_DB)" \
		--no-owner --no-privileges --exit-on-error --single-transaction \
		< "$(DUMP)"
