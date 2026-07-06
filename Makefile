SHELL := /bin/sh

.PHONY: help fetch build verify package ci release-assets clean

help:
	@printf '%s\n' \
	  'make fetch          Fetch and verify the pinned upstream source' \
	  'make build          Build static linux/amd64 and linux/arm64 binaries' \
	  'make verify         Verify architecture, linkage and embedded version' \
	  'make package        Generate metadata, SBOMs (if Syft exists), checksums' \
	  'make ci             Fetch, build and verify' \
	  'make release-assets Fetch, build, verify and package release assets' \
	  'make clean          Remove generated source cache and artifacts'

fetch:
	./scripts/fetch-upstream.sh

build: fetch
	./scripts/build.sh

verify:
	./scripts/verify-artifacts.sh

package:
	./scripts/package.sh

ci: build verify

release-assets: build verify package

clean:
	./scripts/clean.sh

