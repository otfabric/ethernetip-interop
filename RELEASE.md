# ethernetip-interop Releases

## How a release is made

1. Write the notes of the version below and set `interop_version` in `versions.yaml` to it, in the same change. `make validate` (and CI) fails when RELEASE.md has no notes for `interop_version`.
2. `make ci` on the commit to release.
3. Run the `Release` workflow on `main` from the Actions tab and pick the bump (`patch` by default, `minor` or `major`) that gives `vX.Y.Z`, or push the tag `vX.Y.Z` yourself. The release workflow runs one job on an amd64 runner and one on an arm64 runner: each validates (including the notes of the tag), builds every image natively with `ADAPTER_VERSION` set to the tag, runs the smoke test and the cross-stack self-test on those images and pushes exactly those images to GHCR as `<image>:vX.Y.Z-build.<run>.<attempt>-amd64` and `-arm64`. A last job joins the two into the multi-arch `<image>:vX.Y.Z` and creates the GitHub release with the notes and the image digests in its body, `manifest.json` (upstream pins and the digests of the multi-arch images) and `checksums.txt`.
4. Consumers pin the digests.

The notes are the body of the GitHub release, followed by the image digests:
everything after the heading `## vX.Y.Z` up to the next line that is exactly
`---` (`scripts/release-notes.sh vX.Y.Z` prints it). This is the format of
every otfabric repository and the rule of the shared release workflow, so:
one section per version, newest first, each ending with a `---` line, and no
`---` line inside a section.

Tags are immutable, and the scripts that push them enforce it. A fix is a new version. When a release breaks off after its images were joined, repeat only the failed job: a new run builds other images, and the version tag refuses them.

The `ethernetip-interop-otfabric` image is not part of these releases. It has its own
manual workflow and no releases (`own/go-ethernetip/README.md`).

Release only when the reference images or what they are tested with change:
an adapter, an upstream pin, a base image, a case, a fixture, the contract,
a schema or a script the release runs. A change to the own stack alone, a
new run of the `ethernetip-interop-otfabric` image or a documentation change
is merged to `main` and waits for the next release that has one of these;
it gets no release of its own. Such a release would rebuild the same images
under new digests, consumers would re-pin to them without a different
result, and a new go-ethernetip release would lead to another own-image
build and another release. The first paragraph of the notes says whether
the reference images changed, so that a consumer can skip a release that
does not change them.

| What changed | Version |
|--------------|---------|
| Contract or fixture format changed incompatibly | major |
| New operation, behaviour, fixture, adapter or document field | minor |
| Upstream pin, base image or bug fix with unchanged contract | patch |

---

## v0.11.0

**Date:** 2026-12-30
**Previous release:** v0.10.6

The reference images change: the contract is 1.1 and every image has a new fixture, on the same upstream pins. Nothing a consumer uses is removed or changes its meaning.

- **Fixture `logix-engineering`**: a controller with nested structures without a STRING, tags of two programs, a read-only tag and a BOOL. cbsigma serves it. The fixture format gains tags of a program (`Program:<program>.<tag>`) and the tag field `access`; a server adapter that does not know them does not serve the fixture.
- **Eight cases**: `logix-bit-write` on the `logix` fixture, and `logix-bool`, `logix-member`, `logix-member-of-element`, `logix-program-read`, `logix-program-write`, `logix-read-only` and `logix-unknown-tag` on the new one.
- **Declared after a run**: libplctag's ab_server serves Read-Modify-Write (`readModifyWrite`), cpppo 6.1.0 the tag list (`tagList`). pycomm3's and go-ethernet-ip's Logix cases, which need the tag list, now run against cpppo.
- **`tag-list` compares the names**, not only their number. The one addition it accepts is a tag `Assembly<instance>` for an assembly of the fixture, which cpppo has.
- **Known incompatibility**: enip v0.2.1 applies the index of an array element to the last member of the path, so it refuses `Axes[1].Cycles` (0xFF/0x2105) to every client, and reads and writes `Axes[0].Samples[2]` for `Axes[1].Samples[2]` without an error.
- Five more known incompatibilities that the new declarations uncovered, each with its source: pycomm3, libplctag, gologix and go-ethernet-ip against cpppo, and pycomm3's bit write against ab_server.
- The cpppo adapter reports an extended status in `extendedStatus`; it was a list in `status`, which the schema does not allow.
- The own adapter serves the new fixture and writes bits with Read-Modify-Write.

---

## v0.10.6

**Date:** 2026-12-24
**Previous release:** v0.10.5

The cpppo and gologix images change upstream versions; the others are rebuilt from the same upstream pins, most of them on newer base images. The contract does not change.

- **gologix 0.46.0-beta** (was 0.45.0-beta), which fixes what this harness reported: danomagnum/gologix#79 (libplctag's tag list now passes), #80 and #81. The adapter gives each tag a Symbol instance, so a tag can be read by the instance the tag list reports. go-ethernet-ip's read of several tags stays a known incompatibility for another reason: it sends a Multiple Service Packet through Unconnected_Send, which gologix answers 0x08.
- **cpppo 6.1.0** (was 5.8.0). Its Class 3 client starts the sequence count at 1, and OpENer now answers its first request. cpppo 6.1.0 also serves the Logix tag list, which the adapter does not declare yet.
- Two known incompatibilities are removed; the others with cpppo and gologix were checked against the new sources, and their links moved.
- Base images: Debian trixie-slim, Go 1.27.5, .NET 10.0 SDK and runtime.
- The own stack is on go-ethernetip v0.21.0 (#85).

---

## v0.10.5

**Date:** 2026-12-14
**Previous release:** v0.10.4

The gologix image changes; the other twelve reference images are rebuilt from the same upstream pins as v0.10.4.

- **gologix adapter: tags at the empty route.** gologix finds the tags of an Unconnected_Send by its route, and the adapter served them at `1,<slot>` and `20 02` only. rseip sends Unconnected_Send with an empty route, which gologix answered 0x05 (tag list) or with a closed connection (Read and Write Tag). The adapter now serves the tags at the empty route as well: rseip's Read Tag and tag list against the gologix server pass, and their known incompatibilities are removed (CI: 400 passed, 0 failed, 47 known, 814 n/a; was 398, 49). rseip's Write Tag stays a known incompatibility with a new reason: it reads the array back with Read Tag Fragmented, which gologix answers 0x08 through Unconnected_Send.
- Known incompatibilities name the gologix reports: danomagnum/gologix#79 (connected Multiple Service Packet leaves out replies: libplctag's tag list), #80 (an unknown route closes the connection) and #81 (Read Tag by Symbol instance: go-ethernet-ip).
- RELEASE.md: a release only when the reference images or what they are tested with change (#80).
- The own stack is on go-ethernetip v0.20.4 (#79); its run on harness v0.10.4 had the same result as v0.20.3.

---

## v0.10.4

**Date:** 2026-12-13
**Previous release:** v0.10.3

The thirteen reference images are rebuilt from the same upstream pins as v0.10.3, with no adapter, contract or fixture change. The only change since v0.10.3 is to the own stack, which is not part of a release:

- **The own stack is on go-ethernetip v0.20.3** (#76), whose only change is its interop suite's move to harness v0.10.3. This is the first published own image with the Class 1 timeout multiplier 3 of v0.10.3. The Own stack workflow (run 49152664204) published `ethernetip-interop-otfabric:v0.20.3` and `:latest` after it passed against harness v0.10.3's references on amd64 and arm64: 610 passed, 0 failed, 58 known (v0.20.2 on harness v0.10.1: 595 passed, 55 known). The new passes are the own client against the gologix 0.45.0-beta server: ListServices, the tag list and exclusive-owner I/O. COMPATIBILITY.md records that run (#77).

---

## v0.10.3

**Date:** 2026-12-13
**Previous release:** v0.10.2

- **gologix 0.45.0-beta** (was 0.44.0-beta; #73). Its server now answers ListServices with its own command (0x04, was SendRRData 0x6F; the name NUL-padded) and Forward_Close, and serves the tag list (Get_Instance_Attribute_List on the Symbol object, controller scope), so the gologix adapter declares `listServices` and `tagList` as a server and gives gologix each array tag's dimension. New passes against the gologix server: ListServices for cpppo, gologix, rseip and go-ethernet-ip (loki-os); the tag list for gologix, pycomm3, pylogix, node-ethernet-ip, go-ethernet-ip and enip; pycomm3's Logix Read and Write Tag, which need the tag list first. New known incompatibilities, gologix at fault unless noted: libplctag's tag list (sent inside a Multiple Service Packet, whose reply gologix leaves out), rseip's tag list (Unconnected_Send with an empty route: 0x05), go-ethernet-ip's (loki-os) Read Tag by Symbol instance, and etherip's ListServices (etherip keeps the NUL padding of the name). The own image's I/O against gologix now closes cleanly: that known incompatibility is removed.
- **Class 1 timeout multiplier 3** in the cpppo adapter and the own adapter (was each stack's default, 0: the connection expired after 4 RPIs, 40 ms at the 10 ms RPI of the cases). One scheduling stall of a container ended a connection: cpppo's input-only case against OpENer and the own image's I/O against itself failed about one run in three or four locally.
- `scripts/test_check_versions.py` reads the gologix version from `go.mod` instead of naming it.
- CI: `scripts/retry.sh` retries pushes that GHCR answers with "unknown blob" (#72).

---

## v0.10.2

**Date:** 2026-12-12
**Previous release:** v0.10.1

The thirteen reference images are rebuilt from the same upstream pins as v0.10.1, with no adapter, contract or fixture change. The only change since v0.10.1 is to the own stack, which is not part of a release:

- **The own stack is on go-ethernetip v0.20.2** (#70), whose only change is its interop suite's move to harness v0.10.1. The Own stack workflow (run 48969210239; its arm64 push hit a GHCR `unknown blob` error and was rerun) published `ethernetip-interop-otfabric:v0.20.2` and `:latest` after it passed against harness v0.10.1's references on amd64 and arm64: 595 passed, 0 failed, 55 known, the same as v0.20.1. COMPATIBILITY.md records that run.

---

## v0.10.1

**Date:** 2026-12-12
**Previous release:** v0.10.0

The thirteen reference images are rebuilt from the same upstream pins as v0.10.0, with no adapter, contract or fixture change. The only change since v0.10.0 is to the own stack, which is not part of a release:

- **The own stack is on go-ethernetip v0.20.1** (#67), which removes unreachable negotiation code; no behaviour change. The Own stack workflow (run 48957323295) published `ethernetip-interop-otfabric:v0.20.1` and `:latest` after it passed against harness v0.10.0's references on amd64 and arm64: 595 passed, 0 failed, 55 known. COMPATIBILITY.md records that run.

---

## v0.10.0

**Date:** 2026-12-12
**Previous release:** v0.9.4

- **The own stack is on go-ethernetip v0.20.0** (#63), which adds Forward_Open size negotiation and enforces Class 3 sizes. The Own stack workflow published `ethernetip-interop-otfabric:v0.20.0` and `:latest` after it passed against harness v0.9.4's references on amd64 and arm64: 591 passed, 0 failed, 54 known. COMPATIBILITY.md records that run and the own image's pairings.
- **cpppo opens Class 3 and Class 1 input-only connections** as a client. `get-attribute`, `set-attribute` and `get-attributes-all` take `--connected` (cpppo's `proxy_connected`), and `io` opens an input-only connection with cpppo 5.8.0's `implicit` scanner; any other `io` connection is a usage error. The client declares `class3` and `inputOnly`, not `class1`. The `io-input-only` case now needs only `inputOnly` from the client. Against OpENer, cpppo's Class 3 is a known difference: cpppo's first sequence count is 0, which OpENer takes for a repeat and does not answer.
- **`print-eds` (cpppo):** the cpppo image prints the EDS that cpppo 5.8.0 generates for a fixture's input-only connection (`opener-sample` by default). It gives consumers an EDS from an independent generator to parse. The creation date is fixed, so the output is stable for a given fixture and cpppo version. On the other images `print-eds` is an unknown command (exit 2), and the smoke test checks both cases.
- **COMPATIBILITY.md** is regenerated from #66's CI run, which is the same on amd64 and arm64: 386 passed, 0 failed, 45 known, 830 n/a. The new results are cpppo → opener input-only I/O, and cpppo's Class 3 to cpppo and to cbsigma. cpppo → opener Class 3 is known.

---

## v0.9.4

**Date:** 2026-12-12
**Previous release:** v0.9.3

### Changed

- **Every pin behind the latest upstream is updated** (#39):
  - **cpppo 5.2.5 → 5.8.0** (wheel SHA-256 `59857c996229b16c294bec72e65f4dc92b228f145fd56fc23aed8901c7869640`, tag commit `bce7a505fd5be7ee0af0b20b3c71e43b50047b89`). The licence is unchanged, the same dual GPL-3.0 text, and the image keeps using it under the GPL. The dependency `crypto_licensing`, already declared in 5.2.5, is still not installed: no cpppo module imports it. cpppo still declares the Identity's vendor id, device type and product code as INT, so the adapter keeps refusing values above 32767.
  - **pylogix 1.1.7 → 1.1.8** (wheel SHA-256 `6ad22342bde7fc6672fd7ad25e4a3fd5b6f04f803c474f7a8834a8bdd558a4ba`, tag commit `7c0eb33d297a231eee947f7a4b8fc3096469ce49`). `pylogix/eip.py` is unchanged, so dmroeder/pylogix#273 (#31) stands.
  - **Base images, by digest** (recorded 2026-12-11): debian trixie-slim, python 3.14.10-slim-trixie, golang 1.27.5-trixie, rust 1.100.0-slim-trixie, node 24.22.3-trixie-slim, eclipse-temurin 21.0.13_9-jre-noble, the .NET 10 SDK and runtime, and the tooling's python 3.12.16-slim. Each tag had moved to a new digest.
  - The evidence links of the known differences point to the new revisions, at the same code.
  - Two unit tests of `check-versions` no longer depend on the digest being pinned.
- **libplctag 2.7.2 → 2.7.3** (`1db46c3f3763d9711104dc09f005d0687f0ad2ab`, GitHub archive SHA-256 `80e2a32673fb0a5ee9ac9c30177a06dbdfd7db1cb7927c9c2decf660e25023e1`; licence files unchanged), adapter and `ab_server` (#55).
  - libplctag 2.7.3 sends the route of Unconnected_Send, which 2.7.2 left out.
  - Its `ab_server` accepts a RegisterSession with a non-zero sender context.
  - These two fixes remove 11 known differences: `etherip -> libplctag` logix-write, four `cbsigma -> libplctag` cases, and three `libplctag -> cbsigma` and three `libplctag -> otfabric` generic cases.
  - `etherip -> libplctag` logix-read is still known, now for its real reason (no LINT or LREAL), and `libplctag -> opener` for OpENer's 0x08 to Unconnected_Send.
- **The libplctag server declares the tag list (`tagList`)**, which ab_server serves since 2.7.3. The `tag-list` case now runs against it, and libplctag, pylogix and gologix pass. pycomm3's Logix cases run against it too and are recorded as four known differences: ab_server has no Program Name object (class 0x64), which pycomm3 reads when it opens. Two more known differences are ab_server's: its tag list returns attributes 1, 2, 7 and 8 only, so cB-Sigma's request for attribute 10 gets 0x14; and it finds tags by name only, so lokieip's reads by Symbol instance are refused. The cbsigma adapter now reports a refused tag list with an empty `tags`, as the result schema requires. ab_server 2.7.3 also answers ListIdentity and Identity Get_Attributes_All, but with an identity fixed per PLC type (ControlLogix "1756-L81E/B"), not the fixture's. Those features stay undeclared, and CAPABILITIES.md says so. CAPABILITIES.md also records that libplctag 2.7.3 fails a Logix tag at once when OpENer refuses the connection with 0x0315; 2.7.2 retried until the timeout.
- **The libplctag adapter's raw requests set `allow_packing=0`.** libplctag 2.7.3 packs even a single request in a Multiple Service Packet. When the target refuses that packet, 2.7.3 retries until the timeout instead of returning the reply, which made `libplctag -> opener` error-status and `libplctag -> gologix` get-attributes-all time out. The request is now the one the operation names.
- **The etherip image fetches its Maven plugins from Google's mirror of Maven Central** in the workflows (`MAVEN_MIRROR`), with strict checksums. Maven Central answered 429 to shared runners, and the build failed after five retries. Local builds still use Maven Central.
- **otfabric/engineering policy 1.11** (was 1.9): `.otfabric/policy.yaml`, AGENTS.md, and the policy workflow with otfabric-policy v1.11.2.
- **A failure on `main` opens an issue.** When CI (nightly), Upstream (daily) or Policy (push to `main`) fails, the run opens "<workflow> failed on main", or comments on it while it is open (`failure-on-main.yml`).
- **New TESTING.md**: commands, outcomes, tiers, and what a failure on `main` means.
- **COMPATIBILITY.md records the matrix at the v0.9.4 pins**: 383 passed, 0 failed, 44 known, 834 n/a on amd64 and arm64 (CI, 2026-12-12). Eight table rows changed: five of the ab_server table (its Logix and tag-list rows; cbsigma's Logix cases against it now pass), and three of the cbsigma table, where libplctag 2.7.3's generic requests now pass. The own image's figures are labelled as its last run (2026-11-13).

---

## v0.9.3

**Date:** 2026-12-11
**Previous release:** v0.9.1

v0.9.2 was not published: its notes were merged, but no release was made
from them. This release contains its changes too, listed at the end of
this section.

### Changed

- Base image golang 1.27.4 → 1.27.5 (`golang:1.27.5-trixie`, by digest, recorded 2026-12-11) for the gologix, lokieip and cbsigma adapters and for `make test-go` and `make vulncheck`. Go 1.27.5 fixes GO-2026-7038 (excessive memory use from unused JSON errors when decoding, `encoding/json`), which govulncheck reports as reachable in the gologix adapter through its fixture loading and output. The adapters' sources, upstream pins and `go.mod` are unchanged.
- The image of OT Fabric's own stack (`own/go-ethernetip`, not part of these releases) builds on go-ethernetip v0.18.1 (was v0.17.0) and with the same golang image.

From v0.9.2 (not published):

- The gologix, lokieip and cbsigma adapters' `go.mod` declare `go 1.26.0` (was `go 1.24`), the organisation's Go floor from otfabric/engineering policy 1.9 (GO-001).
- otfabric/engineering policy 1.9: `.otfabric/policy.yaml`, the policy workflow and AGENTS.md (was 1.7).

The reference images keep their pins; they are rebuilt and published as `v0.9.3`.

---

## v0.9.2

**Date:** 2026-12-04 (not published; released as part of v0.9.3)
**Previous release:** v0.9.1

### Changed

- The gologix, lokieip and cbsigma adapters' `go.mod` declare `go 1.26.0` (was `go 1.24`), the organisation's Go floor from otfabric/engineering policy 1.9 (GO-001). The adapters were already built with Go 1.27.4 (`golang:1.27.4-trixie`, by digest); only the language version and the default `GODEBUG` settings of their binaries follow the new directive. Their sources, upstream pins and `go.sum` are unchanged; `go mod tidy` changes nothing else, and `go build` and `go vet` pass (the adapters have no Go tests).
- otfabric/engineering policy 1.9: `.otfabric/policy.yaml`, the policy workflow (`otfabric-policy@v1.9.0`) and AGENTS.md (was 1.7).

The reference images keep their pins; they are rebuilt and published as `v0.9.2`.

---

## v0.9.1

**Date:** 2026-11-30
**Previous release:** v0.9.0

### Changed

- **own/go-ethernetip** (`ethernetip-interop-otfabric`, not part of a release): go.mod requires go-ethernetip v0.10.0 (v0.8.1 at v0.9.0; #37, #38 and #40, unreleased until now, moved it to v0.8.2, v0.8.3 and v0.9.0). The adapter's sources are unchanged; `make -f own/go-ethernetip/Makefile test` (vet and race tests) passes against v0.10.0. go-ethernetip v0.10.0 (engineering policy 1.7) adds a decision point and security events that the image does not set, so its server still serves every client. Its server now ends request contexts with their TCP connection, and application code that ends its goroutine no longer leaves sessions or connections open; the image's `OnWrite` callbacks return normally and it waits on no request context, so its answers do not change.

### Docs

- SECURITY.md names v0.9.x as the supported line (it still said v0.8.x).

The reference images are unchanged in content (same pins); they are rebuilt and published as `v0.9.1`.

---

## v0.9.0

**Date:** 2026-11-15
**Previous release:** v0.8.2

### Changed

- CI has a Go job: gofmt, `go vet`, the race tests and govulncheck v1.9.0 of the gologix, lokieip and cbsigma adapters (`make test-go`, `make vulncheck`) and of the own image's adapter (`make -f own/go-ethernetip/Makefile test vulncheck`), in the golang image the adapters are built with.
- The tooling is pinned by version and digest: shellcheck v0.11.0, Python 3.12.16-slim, binfmt qemu-v10.2.3 and BuildKit v0.34.2 in the Makefile and `scripts/lib.sh`, recorded in `versions.yaml` `tooling`. The fixture and document validators install jsonschema 4.26.0 and its dependencies from `scripts/requirements.txt` with `--require-hashes`, in the workflows and in the Python container of `make validate`, `make documents` and the self-tests.
- `scripts/check-versions.sh` also fails when an adapter's `go.mod` requires another version than its Dockerfile builds, when `go.sum` and `module_sum` disagree, when a base image digest of `own/go-ethernetip/Dockerfile` is not in `versions.yaml`, and when a tool image of the Makefiles or `scripts/lib.sh` is not pinned by digest or not recorded in `versions.yaml`, or the govulncheck version differs. Eight cases in `scripts/test_check_versions.py`.

### Fixed

- `scripts/interop.sh` checks the documents against `schemas/` before it writes results.json, as the scenario `harness.documents`, so a document that does not match is a `fail` in results.json and not only in the exit status; results.json is checked after it is written (`check_documents_and_close` in `scripts/lib.sh`, three cases in `scripts/test_write_results.py`).

### Docs

- `REQUIREMENTS.md` R2.1 lists the thirteen implementations; `SECURITY.md` lists them for upstream reports, names v0.8.x as the supported line and says how each kind of source is verified; README, CONTRIBUTING (the release workflow, moving a Go pin, the tool images) and `own/go-ethernetip/README.md` name the new targets.

The reference images are unchanged in content (same pins); they are rebuilt and published as `v0.9.0`.

---

## v0.8.2

**Date:** 2026-11-13
**Previous release:** v0.8.1

### Changed

- `cbsigma`: cB-Sigma's enip v0.2.1 (was v0.2.0), which fixes the eight issues this harness reported ([cB-Sigma/enip#1](https://github.com/cB-Sigma/enip/issues/1)–[#8](https://github.com/cB-Sigma/enip/issues/8); tracking #18–#24, #27). The adapter now passes the fixture's identity revision to `SetIdentity`. The 43 entries that no longer reproduce are gone (five of them the own image's `otfabric -> cbsigma`, checked with go-ethernetip v0.6.0) from `tests/known-differences.tsv`. The remaining `cbsigma` pairings get the reason that now applies: libplctag's 1-word Unconnected_Send route (`get-attributes-all`), rseip's tag list without dimensions and pylogix reading the template past its end (`tag-list-structures`). The scanner still sends no Forward_Close for I/O connections.
- `eipscanner`: the adapter always puts the configuration instance segment in the Class 1 connection path, `24 00` for `--config 0`, as EEIP.NET, cB-Sigma's enip and go-ethernetip do. cB-Sigma's target refuses a path without it (0x0315). EIPScanner → cbsigma Class 1 I/O now passes.
- `opener`: OpENer master v2.3-592 (`fb90c99`, was v2.3-591), which drops the libcap dependency. libcap is no longer installed in the image.
- `pylogix`: 1.1.7 (was 1.1.6): a fix for UDT values in Multiple Service Packet reads.
- Base images: golang 1.27.4, Python 3.14.10 slim-trixie, Rust 1.100.0, Node.js 24.22.3, Maven 3.9.16 with Temurin 21, the Temurin 21.0.13 JRE, and new digests of Debian trixie-slim and .NET 10 SDK and runtime (recorded 2026-11-12). Closes #9.
- Cross-stack self-test: 369 passed, 0 failed, 46 known incompatibilities (was 328 passed, 86 known).

---

## v0.8.1

**Date:** 2026-11-06
**Previous release:** v0.8.0

### Changed

- The own image's adapter (`own/go-ethernetip`, built by hand, not in this release) reports a tag's type in `tag-list` as its element type, a structure's as its template's name, read from the Template object (`Motor`), as pycomm3, libplctag, gologix, node-ethernet-ip and cbsigma do. The two `tag-list-structures` waivers of the own image are gone: the **Own stack** workflow runs this release's self-tests, and v0.8.0's still listed them.
- The `otfabric -> cbsigma` Class 1 waivers cite [cB-Sigma/enip#8](https://github.com/cB-Sigma/enip/issues/8) (#27): with go-ethernetip v0.5.1 the scanner sends the configuration instance and the connection opens, but cB-Sigma resets its inactivity timer only on a new CIP sequence count and drops it after a few packets.
- Documentation: the cross-stack matrix of the thirteen references in `docs/COMPATIBILITY.md` (328 passed, 0 failed, 86 known), cB-Sigma/enip#8 in the findings and in `docs/CAPABILITIES.md`, `PLAN.md` brought up to date.

The reference images are unchanged in content (same pins); they are rebuilt and published as `v0.8.1`.

---

## v0.8.0

**Date:** 2026-11-06
**Previous release:** v0.7.0

### Added

- A thirteenth reference stack, `cbsigma`: cB-Sigma's [enip](https://github.com/cB-Sigma/enip) v0.2.0 (Apache-2.0, Go), both roles, image `ghcr.io/otfabric/ethernetip-interop-cbsigma`. The server is enip's `server` package (the controller of cB-Sigma's enip-sim since its v0.2.0; enip-sim is pinned in `versions.yaml` but not linked) serving the `logix` and `logix-structures` fixtures: tags, structures, the tag list and templates, Class 3, Unconnected_Send and Class 1 I/O. The client does explicit messaging, Logix tags over Class 3 with Read and Write Tag Fragmented, the tag list with template names, and Class 1 I/O as scanner.
- It is the first reference server with a tag list and templates: pycomm3, libplctag, gologix, node-ethernet-ip and cbsigma browse it, and pycomm3's Logix cases run against it for the first time. Class 1 I/O now runs between independent scanners and targets both ways (EEIP.NET to cbsigma, cbsigma to OpENer).
- Case `logix-write-fragmented`: a whole 300-element array written (Write Tag Fragmented where the client needs it), read back and restored.
- Case `tag-list-structures`: the tag list of the `logix-structures` fixture, each structure tag named after its template. `tests/cases.tsv` takes an optional sixth column, the fixture a case needs; `scripts/interop.sh` serves it in a second container of each server that has it, and records n/a for the others.

### Changed

- A client's Logix cases need `tagList` from the server only when the client uploads the tag list before any tag service (pycomm3, go-ethernet-ip (loki-os): `TAG_LIST_FIRST` in `scripts/interop.sh`). This opens the Logix cases of the other tag-list clients (libplctag, gologix, rseip, node-ethernet-ip, cbsigma) against cpppo, ab_server and gologix.
- After an I/O case that leaves its connection open (no successful Forward_Close), the server is restarted before the next case: OpENer keeps such a connection's exclusive owner and refuses the next one (0x0106).
- The smoke test compares the identity without the revision when `tests/known-differences.tsv` lists the pairing for `list-identity-tcp` (cbsigma's revision is fixed).

### Known differences

- cB-Sigma enip v0.2.0, reported upstream and tracked here: identity revision fixed at 33.11 ([cB-Sigma/enip#1](https://github.com/cB-Sigma/enip/issues/1), #18), 16-bit Message Router and Connection Manager paths ([#2](https://github.com/cB-Sigma/enip/issues/2), #19), Forward_Close of Class 1 connections ([#3](https://github.com/cB-Sigma/enip/issues/3), #20), case-sensitive tag names ([#4](https://github.com/cB-Sigma/enip/issues/4), #21), empty Unconnected_Send route ([#5](https://github.com/cB-Sigma/enip/issues/5), #22), socket address 0.0.0.0 ([#6](https://github.com/cB-Sigma/enip/issues/6), #23), Read Template at the end of a definition ([#7](https://github.com/cB-Sigma/enip/issues/7), #24). Its scanner sends no Forward_Close (documented upstream as not yet done).
- The pairings the newly opened Logix cases and the new cases fail, with the stack at fault and its source: `tests/known-differences.tsv`; the cB-Sigma findings in `docs/COMPATIBILITY.md`.

---

## v0.7.0

**Date:** 2026-11-06
**Previous release:** v0.6.1

### Added

- `own/go-ethernetip` and the manual workflow **Own stack (go-ethernetip)**: OT Fabric's go-ethernetip behind the container contract, published as `ghcr.io/otfabric/ethernetip-interop-otfabric` with go-ethernetip versions as tags. It is not an independent implementation and not part of this or any release, nor of `manifest.json`.
- The scripts take an image through `ADAPTER_IMAGE_<adapter>`, and `results.json` records whether an image is an independent implementation from what it says of itself.
- `make documents`: the smoke and cross-stack self-tests with every document validated.

### Changed

- The repository layout of the other OT Fabric harnesses: `scripts/selftest.sh` is `scripts/interop.sh` (`make interop`, documents in `reports/interop/`, result ids `interop.<case>`), its cases are in `tests/cases.tsv`, and `scripts/known-bugs.tsv` and `scripts/selftest-known.tsv` are `tests/known-bugs.tsv` and `tests/known-differences.tsv`. The contract is unchanged.
- libplctag's `read-tag` takes `--type`, as the contract lists it, and checks it: the cross-stack Logix Read Tag Fragmented and Write Tag cases ran it with `--type` (exit 2).
- lokieip no longer declares `write-tag`: go-ethernet-ip writes a tag only whole, by instance, and the contract's `write-tag` writes elements from element 0. Its write had never run in the cross-stack self-test (no reference server has a tag list, which it needs).
- `tests/known-differences.tsv`: the incompatibilities of the reference stacks with the own image (libplctag's Unconnected_Send without its route, etherip's ListServices name and its missing LINT and LREAL, cpppo's 15-octet ListServices name, and gologix's Class 1 target), which run only with that image.

---

## v0.6.1

**Date:** 2026-11-01
**Previous release:** v0.6.0

### Changed

- Policy 1.2: build output in `bin/` and `release/`, and shared CI at v3.3.0.

---

## v0.6.0

**Date:** 2026-10-31
**Previous release:** v0.5.0

### Added

- Adds `results.json` in the interop-result-v1 format.
- Policy 1.2: build output in `bin/` and `release/`, and shared CI at v3.3.0.

---

## v0.5.0

**Date:** 2026-10-26
**Previous release:** v0.4.0

## Summary

A weekly check of every pin against the latest upstream, with candidate
builds and self-tests of newer upstreams; OpENer moves to its master head.

## Changes

- **Upstream candidates** workflow (`.github/workflows/candidate.yml`, weekly
  and on demand): `scripts/latest-upstream.py` compares each adapter's pin
  with the newest release (libplctag, gologix, cpppo, pycomm3, pylogix,
  nodeeip) or with the head of the default branch (opener, eipscanner,
  etherip, eiprs, eeip, lokieip); where a pin is behind, the adapter is built
  on the latest upstream and smoke- and cross-stack-tested against the other
  pins. The decision table goes to the Job Summary and to an issue that stays
  open while any pin is behind. Pins are never moved automatically.
- **`make candidate-<adapter> CANDIDATE_VERSION=... CANDIDATE_SHA=...`**:
  every Dockerfile accepts another upstream through `UPSTREAM_VERSION` and
  `UPSTREAM_SHA`. At the pin the release build and its hash checks are
  unchanged; any other value takes a candidate path (no recorded hash, says
  `candidate build: ...` on stderr). The opener and libplctag images now
  write the built upstream into their capability document at build time.
- **`scripts/known-bugs.tsv`**: known bugs of specific upstream versions,
  recorded as `known` by the self-test for candidate builds.
- **OpENer** 2.3-588 (`d8820ef`) → 2.3-591 (`0e1ab7e`), found by the first
  candidate run: the three new upstream commits only update OpENer's own CI
  workflow; the candidate passed the smoke test and the cross-stack self-test
  unchanged (186 passed, 0 failed).

---

## v0.4.0

**Date:** 2026-10-26
**Previous release:** v0.3.0

## Summary

A twelfth reference stack: loki-os's go-ethernet-ip, a Go Logix-oriented
originator (image `ghcr.io/otfabric/ethernetip-interop-lokieip`, WTFPL).

## Changes

- **Adapter** `lokieip`: ListIdentity and ListServices over TCP, generic
  attribute services direct, routed (Unconnected_Send) or over Class 3,
  Multiple Service Packet, Logix read, scalar write, read-tags and tag list.
  Its quirks are in [docs/CAPABILITIES.md](docs/CAPABILITIES.md); two known
  incompatibilities with OpENer and cpppo are in
  `scripts/selftest-known.tsv`.
- **Image labels**: gologix's image declares `MIT AND BSD-2-Clause` (it
  contains crc16), lokieip's `MIT AND WTFPL`.

---

## v0.3.0

**Date:** 2026-10-26
**Previous release:** v0.2.0

## Summary

Seven more reference stacks, in five more languages: libplctag (C, with its
ab_server simulator as a target), gologix (Go, client and a target with
Class 1 I/O), pylogix (Python), etherip (Java), eip-rs (Rust),
node-ethernet-ip (TypeScript) and EEIP.NET (C#, a scanner with Class 1 I/O,
multicast and listen-only). Eleven images, all behind container contract
1.0; the self-test now runs every client against four servers.

## Images

| Image | Upstream | Roles |
|-------|----------|-------|
| `ghcr.io/otfabric/ethernetip-interop-libplctag` | libplctag v2.7.2 (`7712ed7`), used under MPL-2.0 | server (ab_server, `logix` fixture) and client |
| `ghcr.io/otfabric/ethernetip-interop-gologix` | gologix v0.44.0-beta (`647a0b8`), MIT | server (`logix`, `adapter` fixtures; Class 1 I/O) and client |
| `ghcr.io/otfabric/ethernetip-interop-pylogix` | pylogix 1.1.6, Apache-2.0 | client |
| `ghcr.io/otfabric/ethernetip-interop-etherip` | etherip main `ce0688a` (V1.0-67), EPL-1.0 | client |
| `ghcr.io/otfabric/ethernetip-interop-eiprs` | eip-rs (rseip) main `16e2236` (0.3.1-2), MIT | client |
| `ghcr.io/otfabric/ethernetip-interop-nodeeip` | node-ethernet-ip 2.0.0, MIT | client |
| `ghcr.io/otfabric/ethernetip-interop-eeip` | EEIP.NET master `58b91a0` (1.6.0), MIT | client (scanner) |

## Changes

- **Adapters**: the seven above, each with its capability document and its
  quirks in [docs/CAPABILITIES.md](docs/CAPABILITIES.md).
- **pycomm3 adapter**: `read-tags` with a single tag works (pycomm3 returns
  a single result instead of a list).
- **Smoke test**: a server is probed with ListIdentity only when it declares
  it, otherwise with a Read Tag of its fixture (ab_server has no
  ListIdentity); a client whose unconnected request a server refuses is
  tried over Class 3 when it declares Class 3.
- **Tooling**: `check-versions.sh`, the self-test and the release workflow
  take the adapters from the Makefile instead of naming them; the release's
  `manifest.json` keys `upstream` and `images` by adapter name (it named
  OpENer, EIPScanner, cpppo and pycomm3 before).
- **CI**: two-hour job limits for the larger build.

---

## v0.2.0

**Date:** 2026-10-26
**Previous release:** v0.1.0

## Summary

More cases, no change to existing behaviour: configuration data for Class 1
connections, Logix bit writes, structures and STRING for pycomm3, and a
fourth fixture, `logix-structures`. Contract 1.0 and fixture schema 1.0
gain optional additions only.

## Changes

- **EIPScanner adapter**: `io --config-data HEX` appends a data segment to the connection path; feature `configData`.
- **pycomm3 adapter**: `write-tag --type BOOL` (bits of integers and BOOL array elements, by Read-Modify-Write), `--type STRING` and `--type JSON` (a structure); features `readModifyWrite` and `templates`.
- **OpENer**: declares `configData` (server).
- **Fixtures**: `logix-structures`, a controller with a structure template, structure, STRING, integer and BOOL array tags; the fixture format gains optional `templates`, and tags `strings` and `fields`, with schema and cross-field rules.
- **Capability schema**: feature `configData`.
- **Self-test**: case `io-config-data` (EIPScanner to OpENer passes).
- **Docs**: quirks found by the new cases ([docs/CAPABILITIES.md](docs/CAPABILITIES.md)): OpENer refuses wrong configuration data with 0x0129 and wants the configuration point in a listen-only path; pycomm3 addresses BOOL arrays by DWORD and needs plain BOOL member types in templates.

---

## v0.1.0

**Date:** 2026-10-26
**Previous release:** none

## Summary

First release: four EtherNet/IP reference stacks behind container contract
1.0, three fixtures, and a cross-stack self-test, on linux/amd64 and
linux/arm64.

## Images

| Image | Upstream | Roles |
|-------|----------|-------|
| `ghcr.io/otfabric/ethernetip-interop-opener` | OpENer master `d8820ef41ce30dda06d213438ba81c81de33ffe2` (v2.3-588) | server (target, with Class 1 I/O) |
| `ghcr.io/otfabric/ethernetip-interop-eipscanner` | EIPScanner master `12c89a57ec2e7449efb1348be52af10be9ef9701` (1.3.0-33) | client (scanner, with Class 1 I/O) |
| `ghcr.io/otfabric/ethernetip-interop-cpppo` | cpppo 5.2.5 (greenery 2.1) | server (Logix-style simulator) and client; GPL-3.0 |
| `ghcr.io/otfabric/ethernetip-interop-pycomm3` | pycomm3 1.2.16 | client (CIP and Logix) |

Base images: Debian trixie-slim and Python 3.14.8 slim-trixie, by digest
([versions.yaml](versions.yaml)).

## Contents

- **Container contract 1.0** ([docs/CONTAINER_CONTRACT.md](docs/CONTAINER_CONTRACT.md)): `server`, `client` with thirteen operations (`list-identity`, `discover`, `list-services`, `get-attribute`, `set-attribute`, `get-attributes-all`, `multiple-get`, `identity`, `io`, `read-tag`, `read-tags`, `write-tag`, `tag-list`), `print-capabilities`, `print-fixture`, `version`; the networking rule for Class 1 I/O (originator and target on one Docker network, no NAT).
- **Fixtures** ([docs/FIXTURES.md](docs/FIXTURES.md)): `opener-sample`, `adapter`, `logix`, with a JSON Schema and cross-field validation.
- **Schemas** of the capability and client result documents (`schemas/`).
- **Self-tests**: `make smoke` (the contract of each image) and `make selftest` (every client against every server for what both declare), with every document checked against the schemas. Results in [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).
- **Adapters**: the cpppo server now loads the fixture's identity into cpppo (it ran with cpppo's default identity before), stops cleanly on SIGTERM, and refuses fixtures cpppo cannot serve (an output-to-input echo; vendor id, device type or product code above 32767); cpppo's client gained `list-services`. EIPScanner's adapter rejects unknown flags, `--connected`, `--multicast` and `--transport tcp` as usage errors. pycomm3's `list-identity --transport udp` uses `discover()`, and `--timeout-ms` sets its socket timeout. All four: a capability document with upstream, version and features per role; `upstreamVersion` in `version`; `print-fixture` refuses names with path separators.

---
