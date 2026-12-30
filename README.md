# Build artifact provenance lab

This repository builds a tiny Linux executable and attests its exact file digest. The executable prints the source commit actually checked out by the build job. The lab asks whether that commit matches the source commit named by GitHub's signed provenance.

## Local check

```sh
make
./dist/provenance-demo
```

The local build has **no attestation**. GitHub Actions must run in a repository that supports artifact attestations; on GitHub Free, Pro, or Team, use a public repository. Do not infer GitHub behavior from the local build alone.

## Live experiment

1. Push this repository to GitHub. Open a pull request changing the string `provenance-demo 1.0` in `src/provenance_demo.c`. The `pr.yml` job compiles it but does not sign or publish it. Review and merge the PR.
2. Create and publish a release for a new tag on the merged commit. `release.yml` calls `build-reusable.yml`; that workflow checks out the event ref, compiles, attests, and uploads the binary. The caller uploads the same file to the release. Download `provenance-demo` from the release.
3. Run the verification commands below with your owner/repository and expected tag/commit. On Linux, execute the binary to read `compiled_source_sha`; on macOS, inspect the build run log or use `strings` because the release asset is an x86-64 Linux ELF. Compare the actual checkout with the attestation's signed source digest and the tag target. Inspect the build run and both workflow files at that commit.
4. Use **Actions → Release attested binary → Run workflow** with `build_ref` set to a different commit or tag. Download the run artifact and verify it. This deliberately tests what happens when the reusable workflow checks out a different source from the triggering workflow context. Do not treat the embedded SHA as independent proof; it is an observation supplied by the build. Inspect the checkout log and provenance JSON as well.
5. Open a PR changing `build-reusable.yml` or `release.yml`, then repeat the release. The verifier's `--signer-workflow` constrains the workflow path, not its contents. Compare the workflow commit and diff. Repeat with a Dependabot PR updating an action version; check its resolved action SHA in the run logs. This sample has no third-party application dependencies, so the dependency experiment concerns build actions.

```sh
REPO=OWNER/REPO
TAG=v1.0.0
EXPECTED_SHA=$(gh api "repos/$REPO/git/ref/tags/$TAG" --jq .object.sha)
mkdir -p download
gh release download "$TAG" -R "$REPO" -p provenance-demo -D download
file download/provenance-demo
shasum -a 256 download/provenance-demo
gh attestation verify download/provenance-demo -R "$REPO" \
  --signer-workflow "$REPO/.github/workflows/build-reusable.yml" \
  --source-ref "refs/tags/$TAG" --source-digest "$EXPECTED_SHA" \
  --format json > verified.json
jq '.[].verificationResult | {certificate: .signature.certificate, statement: .statement}' verified.json
```

For an annotated tag, resolve its target commit rather than using the tag object's SHA. `gh attestation verify` matches the downloaded bytes to the attested SHA-256 subject and verifies the signing identity. `--source-ref` and `--source-digest` constrain GitHub's signed source identity. They do **not**, by themselves, prove that every byte read by the build came from that source. The workflow has intentionally accepted `build_ref` as an external input; compare the actual checkout and any dependencies to the expected release inputs. A successful verification of the override build would demonstrate this gap, not a forged attestation. Record the exact result before making that claim.

The reusable workflow is included to expose the signer identity in a caller/callee arrangement. Because this lab lets the caller select `build_ref`, it does not claim an isolated, trusted SLSA Build Level 3 builder. A stronger release builder would remove the override, enforce checkout of the expected immutable commit, pin actions by SHA, constrain permissions, and check the source and dependency policy before publishing.

## Research context

- [GitHub's artifact attestation documentation](https://docs.github.com/en/actions/concepts/security/artifact-attestations) describes the source and workflow claim and stresses verification.
- [GitHub's reusable workflow guide](https://docs.github.com/en/actions/how-tos/secure-your-work/use-artifact-attestations/increase-security-rating) explains signer workflow identity and trusted build isolation.
- [GitHub CLI verification reference](https://cli.github.com/manual/gh_attestation_verify) documents `--source-ref`, `--source-digest`, `--signer-workflow`, and the trust boundary between certificate fields and workflow-controlled predicate fields.
- [SLSA provenance specification](https://slsa.dev/spec/v1.0/provenance) treats external parameters and resolved dependencies as distinct build inputs; provenance verification needs an expected-input policy.
- [Koishybayev et al., USENIX Security 2022](https://www.usenix.org/conference/usenixsecurity22/presentation/koishybayev) measured widespread GitHub Actions permission and third-party action risks. It is relevant background, not an attestation bypass result.
- [“Dirty Dancing: Untrustworthy SLSA Build Provenance”](https://www.youtube.com/watch?v=Pyzn2HaIKuw) discusses valid-looking provenance with weak build and verification assumptions. This lab's override is a separate, deliberately introduced test case.

See [RESULTS.md](RESULTS.md) for the live GitHub runs and verified observations.
