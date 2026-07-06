# Security

This repository does not modify the Coraza SPOA source. It builds an exact,
pinned upstream commit.

Before updating `upstream.env`:

1. Review the upstream release and changelog.
2. Confirm that the tag resolves to the recorded full commit.
3. Review changes between the old and new commits.
4. Run CI before publishing a release.

Do not publish artifacts from unreviewed branches or arbitrary upstream refs.
Do not store GitHub tokens or signing secrets in this repository.

Report Coraza vulnerabilities through the upstream project security process:
https://github.com/corazawaf/coraza-spoa/security

