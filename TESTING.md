# Testing

How the reference stacks are tested, where each test runs, and what a failure on `main` means. When CI runs which workflow is in [CONTRIBUTING.md](CONTRIBUTING.md#when-ci-runs); how to add an adapter, a fixture or a case is there too.

The tests need no hardware. Every adapter runs in its own container, and the stacks are tested against each other on a private Docker network. What that shows, and what it does not, is in [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).

## Commands

| Command | What it runs |
|---|---|
| `make validate` | `versions.yaml` against the Dockerfiles, `requirements.txt` files and `go.mod`s (`scripts/check-versions.sh`); RELEASE.md has the notes of `interop_version`; the unit tests of the result scripts (`scripts/test_*.py`); every fixture against its schema and the cross-field rules |
| `make lint` | shellcheck of the scripts and the OpENer entrypoint |
| `make test-go`, `make vulncheck` | gofmt, vet, race tests and govulncheck of the Go adapters, with the Go of their images |
| `make image-<adapter> smoke-<adapter>` | Builds one image and checks it against the [container contract](docs/CONTAINER_CONTRACT.md) |
| `make interop` | The cross-stack self-test: every client against every server, case by case (`tests/cases.tsv`); documents and `summary.md` / `summary.tsv` in `reports/interop/`. `ONLY_SERVERS="cbsigma"` with a `REPORT_DIR` of its own runs one server's part, so that the parts can go side by side |
| `own/ethernetipctl/simulator.sh` | Every client with Logix tags against the published simulated Logix controller of ethernetipctl ([README](own/ethernetipctl/README.md)); documents in `reports/simulator/` |
| `make candidate-<adapter> CANDIDATE_VERSION=… CANDIDATE_SHA=…` | The same self-test with one adapter built on another upstream than its pin |
| `make ci` | validate, lint, test-go, vulncheck, every image, smoke and interop: what CI runs, locally |

`ADAPTERS="opener eipscanner"` narrows smoke and interop; `VERBOSE=1` shows every check.

## Outcomes

Every case ends as one of:
- **pass**;
- **fail**;
- **known-difference**: listed in `tests/known-differences.tsv`, with the stack at fault and evidence;
- **unsupported**: a side does not declare the operation or feature;
- **not-tested**: the fixture lacks what the case needs.

A known difference is never counted as a pass. When one starts passing, the run fails, so that its entry is removed. `tests/known-bugs.tsv` does the same for bugs of a specific upstream version, for candidate builds only. A run with no pass fails.

## Tiers

| Tier | Trigger | Workflow | Contents |
|---|---|---|---|
| Pull request | every pull request that is not documentation only | `pr.yml` → `ci.yml`, `policy.yml` | validate, lint, the script unit tests, the Go job, and on an amd64 and an arm64 runner: every image, smoke, the cross-stack self-test, the clients against the simulated Logix controller |
| Nightly | 03:41 UTC, or by hand | `ci.yml` | The same on `main`: catches drift in what the pinned builds fetch |
| Daily upstream | 00:15 UTC, or by hand | `upstream.yml` | Every pin against the latest upstream; each newer upstream is built as a candidate and run through the whole self-test; the result goes to the issue "Upstream releases: pins behind the latest" |
| Release | `vX.Y.Z` tag, or the Release workflow | `release.yml` | validate, every image, smoke and the self-test on both architectures, then the push of exactly those images |

Registry and network operations are retried on transient errors only (`scripts/retry.sh`: rate limiting, 5xx, timeouts). Any other failure is returned at once: a retry never hides a test failure.

## Failures on main

A failure on `main`, in a nightly or upstream run or a run on a push to `main`, is a finding, not noise:

- **It is recorded in an issue.** `failure-on-main.yml` opens "<workflow> failed on main" with the label `bug` when CI, Upstream or Policy fails on a schedule or a push to `main`, or comments on that issue while it is still open. A failing candidate build does not fail the Upstream run; it is reported in the upstream issue, and a regression of a candidate gets an issue of its own.
- **A rerun is not a cause.** A rerun may unblock work, but the issue stays open until the failure is understood:
  - for a case that fails rarely, reproduce it with `make interop ADAPTERS="<client> <server>"`, repeated and under CPU contention;
  - read the result document and the containers' logs (uploaded with the run);
  - decide which stack is right, by the specification.
- **Then fix it in one of these ways:**
  - fix the adapter or the fixture;
  - report the bug upstream and list the case in `tests/known-differences.tsv` with its evidence;
  - for an infrastructure cause (a registry outage), give the cause in the issue and close it.
