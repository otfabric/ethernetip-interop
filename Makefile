# Self-documented Makefile (https://marmelab.com/blog/2016/02/29/auto-documented-makefile.html)
# Run 'make' or 'make help' to list targets.
#
# Pre-push gate:  make ci
# Quick check:    make images smoke

.DEFAULT_GOAL := help

REGISTRY  ?= ghcr.io/otfabric
VERSION   ?= dev
PLATFORMS ?= linux/amd64,linux/arm64

# Registry of the base images (debian, python). They are pinned by digest in
# the Dockerfiles, so any mirror of Docker Hub's official images gives the
# same build. The workflows set
#   BASE_REGISTRY=mirror.gcr.io/library
# because anonymous pulls from Docker Hub are rate limited per runner address.
BASE_REGISTRY ?= docker.io/library

# Maven repository the etherip build fetches its plugins from, in place of
# Maven Central (repo.maven.apache.org), which answers 429 to shared runners.
# Empty: Maven Central. The workflows set Google's mirror of it.
MAVEN_MIRROR ?=

# Registry of the images the build tooling itself runs: BuildKit, the QEMU
# handlers, shellcheck, Python. The workflows set TOOLS_REGISTRY=mirror.gcr.io.
TOOLS_REGISTRY ?= docker.io

# Everything that pulls from or pushes to a registry goes through this: it
# repeats a command that failed on a rate limit, a 5xx or a timeout, and only
# then. See scripts/retry.sh.
RETRY := scripts/retry.sh

# Name of the docker-container builder "make buildx-setup" creates.
BUILDER ?= ethernetip-interop

# Every adapter: built and self-tested everywhere. Override to work on one:
# make smoke ADAPTERS=opener
ADAPTERS ?= opener eipscanner cpppo pycomm3 libplctag gologix pylogix etherip eiprs nodeeip eeip lokieip cbsigma

# The adapters whose images are pushed to the registry: all thirteen, whose
# licences permit redistribution with their notices (THIRD_PARTY_NOTICES.md).
PUBLISHED_ADAPTERS ?= opener eipscanner cpppo pycomm3 libplctag gologix pylogix etherip eiprs nodeeip eeip lokieip cbsigma

image = $(REGISTRY)/ethernetip-interop-$(1)

# The tools the Makefile and scripts/lib.sh run, pinned by version and digest
# (multi-arch indexes) and pulled through TOOLS_REGISTRY; versions.yaml
# (tooling) mirrors them and scripts/check-versions.sh checks both. The
# Python packages of the validators are pinned with their hashes in
# scripts/requirements.txt.
SHELLCHECK_IMAGE ?= $(TOOLS_REGISTRY)/koalaman/shellcheck:v0.11.0@sha256:61862eba1fcf09a484ebcc6feea46f1782532571a34ed51fedf90dd25f925a8d
PYTHON_IMAGE     ?= $(TOOLS_REGISTRY)/library/python:3.12.16-slim@sha256:df5f432ededef71dda688441d1e57f631b2427541ac6cce5cf65da41745d3f76
BINFMT_IMAGE     ?= $(TOOLS_REGISTRY)/tonistiigi/binfmt:qemu-v10.2.3@sha256:400a4873b838d1b89194d982c45e5fb3cda4593fbfd7e08a02e76b03b21166f0
BUILDKIT_IMAGE   ?= $(TOOLS_REGISTRY)/moby/buildkit:v0.34.2@sha256:c5f8862f52499773af85bc07695b2379ef08e8002352b0df2c4864c91d78dabe
PIP_INSTALL      := pip install -q --root-user-action=ignore --disable-pip-version-check --require-hashes --only-binary=:all: -r

export REGISTRY VERSION TOOLS_REGISTRY PYTHON_IMAGE

# image-% and smoke-% are pattern rules, which make ignores for .PHONY
# targets: they depend on FORCE instead.
.PHONY: help all ci validate documents lint test-go vulncheck images smoke interop capabilities print-adapters print-published-adapters run-opener run-cpppo buildx-setup buildx publish publish-arch publish-manifest digests clean FORCE
FORCE:

help: ## Show this help
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z0-9_%-]+:.*?## / {printf "\033[36m%-22s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

all: validate images ## Validate fixtures and build the local images

ci: validate lint test-go vulncheck images smoke interop ## Full local CI: validate, lint, Go tests and govulncheck, build, smoke and cross-stack self-test
	@echo ""
	@echo "All local CI checks passed."

# ── Validation ───────────────────────────────────────────────────────────────

validate: ## Check versions.yaml against the build files and RELEASE.md; validate every fixture against the schema and the cross-field rules
	@scripts/check-versions.sh
	@scripts/release-notes.sh > /dev/null && echo "ok   RELEASE.md has the notes of interop_version"
	@python3 -m unittest discover -q -s scripts -p 'test_*.py'
	@echo "Validating fixtures..."
	@if python3 -c 'import jsonschema' 2>/dev/null; then \
		python3 scripts/validate-fixtures.py --require-schema; \
	else \
		echo "(jsonschema not installed locally: running the validator in a container)"; \
		$(RETRY) docker run --rm -v "$(CURDIR):/work:ro" -w /work $(PYTHON_IMAGE) \
			sh -c '$(PIP_INSTALL) scripts/requirements.txt && python scripts/validate-fixtures.py --require-schema'; \
	fi

lint: ## Shellcheck the scripts and the OpENer entrypoint (the installed shellcheck, or a container when there is none)
	@echo "Linting scripts..."
	@if command -v shellcheck >/dev/null 2>&1; then \
		shellcheck --severity=warning -x -P scripts scripts/*.sh adapters/opener/*.sh own/*/*.sh; \
	else \
		$(RETRY) docker run --rm -v "$(CURDIR):/mnt:ro" -w /mnt $(SHELLCHECK_IMAGE) \
			--severity=warning -x -P scripts scripts/*.sh adapters/opener/*.sh own/*/*.sh; \
	fi

# ── Go adapters: vet, race tests, govulncheck ────────────────────────────────
# In the golang image the adapters are built with (the digest of their
# Dockerfiles; scripts/check-versions.sh checks it), so the tests and
# govulncheck see the Go of the images. The module cache is a Docker volume.
# The image of OT Fabric's own stack has the same targets in its own Makefile
# under own/ (REQUIREMENTS.md R1).

GO_IMAGE ?= $(BASE_REGISTRY)/golang:1.27.5-trixie@sha256:9e90ede802d84ae4c908cea5ebd9751386bd5c925d94e51c45b38844341e4e50
GOVULNCHECK_VERSION ?= v1.9.0
GO_MODULES := adapters/gologix adapters/lokieip adapters/cbsigma
go_run = $(RETRY) docker run --rm -v "$(CURDIR):/src" -v ethernetip-interop-gomod:/go/pkg/mod -w /src/$(1) \
	-e GOFLAGS=-mod=readonly -e GOTOOLCHAIN=local $(GO_IMAGE) sh -c '$(2)'

test-go: ## gofmt, vet and race tests of the Go adapters, in the golang image of their Dockerfiles
	@for m in $(GO_MODULES); do \
		echo "Testing $$m..."; \
		$(call go_run,$$m,test -z "$$(gofmt -l .)" && go vet ./... && go test -race -count=1 ./...) || exit 1; \
	done

vulncheck: ## govulncheck the Go adapters, with the Go of the images
	@for m in $(GO_MODULES); do \
		echo "govulncheck $$m..."; \
		$(call go_run,$$m,go run golang.org/x/vuln/cmd/govulncheck@$(GOVULNCHECK_VERSION) ./...) || exit 1; \
	done

# ── Local single-arch images (loaded into Docker; used by smoke and interop) ──

images: $(addprefix image-,$(ADAPTERS)) ## Build every adapter image for the host architecture

image-%: FORCE ## Build one adapter image, e.g. image-opener
	@echo "Building $* image ($(VERSION))..."
	@$(RETRY) docker build \
		--build-arg BASE_REGISTRY=$(BASE_REGISTRY) --build-arg MAVEN_MIRROR=$(MAVEN_MIRROR) --build-arg ADAPTER_VERSION=$(VERSION) \
		--tag $(call image,$*):$(VERSION) \
		--file adapters/$*/Dockerfile \
		.

# ── Self-tests (images must be built) ─────────────────────────────────────────

smoke: $(addprefix smoke-,$(ADAPTERS)) ## Container-contract smoke test of every adapter

smoke-%: FORCE ## Smoke test one adapter, e.g. smoke-opener
	@scripts/smoke.sh $*

interop: ## Cross-stack self-test: every client against every server; documents and summary in reports/interop/
	@scripts/interop.sh $(ADAPTERS)

documents: ## Run the self-tests keeping every document, and validate them against schemas/
	@rm -rf reports && mkdir -p reports
	@REPORT_DIR=reports $(MAKE) --no-print-directory smoke interop
	@echo "Validating documents..."
	@if python3 -c 'import jsonschema' 2>/dev/null; then \
		python3 scripts/validate-documents.py reports; \
	else \
		$(RETRY) docker run --rm -v "$(CURDIR):/work:ro" -w /work $(PYTHON_IMAGE) \
			sh -c '$(PIP_INSTALL) scripts/requirements.txt && python scripts/validate-documents.py reports'; \
	fi

# ── Candidates ────────────────────────────────────────────────────────────────
# Builds one adapter on another upstream than its release pin and self-tests
# it against the other adapters at their pins (built first: make images).
# Every adapter Dockerfile takes its upstream as the build arguments
# UPSTREAM_VERSION and UPSTREAM_SHA (the commit, which every image reports as
# its upstream revision). At the pin, every hash check of the release build
# applies; any other value takes the Dockerfile's candidate path, which says
# "candidate build: ..." on stderr. Bugs of that upstream version listed in
# tests/known-bugs.tsv are reported as known, so that the run shows whether
# everything else works. scripts/latest-upstream.py <adapter> prints the
# latest upstream (latest, latest_sha). Release pins are never modified.

CANDIDATE_VERSION ?=
CANDIDATE_SHA     ?=

candidate-%: FORCE ## Build one adapter on CANDIDATE_VERSION and CANDIDATE_SHA and self-test it, e.g. candidate-opener CANDIDATE_VERSION=2.3-591 CANDIDATE_SHA=<commit>
	@test -n "$(CANDIDATE_VERSION)" || { echo "Error: CANDIDATE_VERSION=<upstream version> is required"; exit 1; }
	@echo "$(CANDIDATE_SHA)" | grep -qE '^[0-9a-f]{40}$$' || { echo "Error: CANDIDATE_SHA=<the upstream commit, 40 hex digits> is required (scripts/latest-upstream.py $* prints it as latest_sha)"; exit 1; }
	@echo "Building $* candidate on $(CANDIDATE_VERSION) ($(CANDIDATE_SHA))..."
	@$(RETRY) docker build \
		--build-arg BASE_REGISTRY=$(BASE_REGISTRY) --build-arg MAVEN_MIRROR=$(MAVEN_MIRROR) --build-arg ADAPTER_VERSION=candidate \
		--build-arg UPSTREAM_VERSION=$(CANDIDATE_VERSION) --build-arg UPSTREAM_SHA=$(CANDIDATE_SHA) \
		--tag $(call image,$*):candidate \
		--file adapters/$*/Dockerfile .
	@for a in $(filter-out $*,$(ADAPTERS)); do docker tag $(call image,$$a):$(VERSION) $(call image,$$a):candidate || exit 1; done
	@VERSION=candidate scripts/smoke.sh $*
	@VERSION=candidate REPORT_DIR=reports/candidate scripts/interop.sh $(ADAPTERS)

capabilities: ## Print the capability document of every adapter
	@for a in $(ADAPTERS); do docker run --rm $(call image,$$a):$(VERSION) print-capabilities; done

print-adapters: ## Print the adapters (ADAPTERS), one line
	@echo $(ADAPTERS)

print-published-adapters: ## Print the adapters whose images are published (PUBLISHED_ADAPTERS), one line
	@echo $(PUBLISHED_ADAPTERS)

# ── Run a reference server ────────────────────────────────────────────────────
# Explicit messaging only from the host: the port is published on loopback,
# through Docker's NAT. Class 1 I/O does not work through it (the target
# sends T->O to the originator's own address at UDP 2222): run the originator
# in a container on the server's network instead (compose.yaml, README).

OPENER_PORT ?= 44818
CPPPO_PORT ?= 44819

run-opener: ## Run the OpENer adapter (opener-sample fixture) with 44818/tcp on 127.0.0.1:$(OPENER_PORT)
	docker run --rm -p 127.0.0.1:$(OPENER_PORT):44818/tcp $(call image,opener):$(VERSION) server

run-cpppo: ## Run the cpppo simulator (logix fixture) with 44818/tcp on 127.0.0.1:$(CPPPO_PORT)
	docker run --rm -p 127.0.0.1:$(CPPPO_PORT):44818/tcp $(call image,cpppo):$(VERSION) server

# ── Multi-arch build and publish ──────────────────────────────────────────────

buildx-setup: ## Prepare multi-arch builds: QEMU handlers and a docker-container builder (pulled through TOOLS_REGISTRY)
	@echo "Installing QEMU handlers and creating builder $(BUILDER)..."
	@$(RETRY) docker run --privileged --rm $(BINFMT_IMAGE) --install arm64,amd64 >/dev/null
	@docker buildx rm $(BUILDER) >/dev/null 2>&1 || true
	@$(RETRY) docker buildx create --name $(BUILDER) --driver docker-container \
		--driver-opt image=$(BUILDKIT_IMAGE) --bootstrap >/dev/null
	@docker buildx inspect $(BUILDER) | grep -E '^(Name|Driver|Platforms)' || true

# Uses the builder of buildx-setup when there is one, the current builder otherwise.
builder_flag = $(shell docker buildx inspect $(BUILDER) >/dev/null 2>&1 && echo --builder $(BUILDER))

buildx: ## Build every image for $(PLATFORMS) under emulation, without pushing (local check; CI builds natively on both)
	@for a in $(ADAPTERS); do \
		echo "Building $$a for $(PLATFORMS)..."; \
		$(RETRY) docker buildx build $(builder_flag) --platform $(PLATFORMS) \
			--build-arg BASE_REGISTRY=$(BASE_REGISTRY) --build-arg MAVEN_MIRROR=$(MAVEN_MIRROR) --build-arg ADAPTER_VERSION=$(VERSION) \
			--file adapters/$$a/Dockerfile . || exit 1; \
	done

publish: ## Build and push the multi-arch images under emulation, from one machine (requires VERSION=vX.Y.Z; the release workflow uses publish-arch and publish-manifest instead)
	@if ! echo "$(VERSION)" | grep -qE '^v[0-9]+\.[0-9]+\.[0-9]+$$'; then \
		echo "Error: VERSION must be in the form v<major>.<minor>.<patch>"; exit 1; fi
	@for a in $(PUBLISHED_ADAPTERS); do \
		echo "Publishing $$a $(VERSION) for $(PLATFORMS)..."; \
		$(RETRY) docker buildx build $(builder_flag) --platform $(PLATFORMS) --push \
			--build-arg BASE_REGISTRY=$(BASE_REGISTRY) --build-arg MAVEN_MIRROR=$(MAVEN_MIRROR) --build-arg ADAPTER_VERSION=$(VERSION) \
			--tag $(call image,$$a):$(VERSION) \
			--file adapters/$$a/Dockerfile . || exit 1; \
	done

# ── Multi-arch publish from native runners ────────────────────────────────────
# The release workflow builds every adapter on an amd64 and on an arm64 runner
# (no emulation), self-tests there and pushes what it tested as
# <image>:<version>-<arch>. A last job joins the two into <image>:<version>.

ARCH ?= $(shell uname -m | sed -e 's/^x86_64$$/amd64/' -e 's/^aarch64$$/arm64/')
ARCHS ?= amd64 arm64

publish-arch: ## Push the local images as <image>:$(VERSION)-$(ARCH) (build and self-test them first)
	@if ! echo "$(VERSION)" | grep -qE '^v[0-9]+\.[0-9]+\.[0-9]+$$'; then \
		echo "Error: VERSION must be in the form v<major>.<minor>.<patch>"; exit 1; fi
	@for a in $(PUBLISHED_ADAPTERS); do \
		got=$$(docker image inspect --format '{{.Architecture}}' $(call image,$$a):$(VERSION)) || exit 1; \
		if [ "$$got" != "$(ARCH)" ]; then echo "Error: $$a:$(VERSION) is $$got, not $(ARCH)"; exit 1; fi; \
		echo "Pushing $$a $(VERSION) for linux/$(ARCH)..."; \
		docker tag $(call image,$$a):$(VERSION) $(call image,$$a):$(VERSION)-$(ARCH) || exit 1; \
		$(RETRY) docker push --quiet $(call image,$$a):$(VERSION)-$(ARCH) || exit 1; \
	done

publish-manifest: ## Join the per-architecture images into the multi-arch <image>:$(VERSION)
	@for a in $(PUBLISHED_ADAPTERS); do \
		echo "Creating $$a $(VERSION) from: $(ARCHS)"; \
		$(RETRY) docker buildx imagetools create --tag $(call image,$$a):$(VERSION) \
			$(foreach arch,$(ARCHS),$(call image,$$a):$(VERSION)-$(arch)) || exit 1; \
		for arch in $(ARCHS); do \
			$(RETRY) docker buildx imagetools inspect $(call image,$$a):$(VERSION) --format '{{json .Manifest}}' \
				| tr -d ' \n' | grep -q "\"architecture\":\"$$arch\"" || { echo "Error: $$a:$(VERSION) has no linux/$$arch image"; exit 1; }; \
		done; \
	done

digests: ## Print "<adapter> <digest>" of the published multi-arch images of VERSION
	@for a in $(PUBLISHED_ADAPTERS); do \
		d=$$($(RETRY) docker buildx imagetools inspect $(call image,$$a):$(VERSION) --format '{{.Manifest.Digest}}') || exit 1; \
		echo "$$a $$d"; \
	done

# ── Clean ─────────────────────────────────────────────────────────────────────

clean: ## Remove test containers, networks, local images and reports
	@docker ps -aq --filter "label=ethernetip-interop.run" | xargs docker rm -f >/dev/null 2>&1 || true
	@docker network ls --format '{{.Name}}' | grep '^ethernetip-interop-' | xargs docker network rm >/dev/null 2>&1 || true
	@docker compose down --remove-orphans 2>/dev/null || true
	@for a in $(ADAPTERS); do docker rmi $(call image,$$a):$(VERSION) $(call image,$$a):candidate 2>/dev/null || true; done
	@rm -rf reports
