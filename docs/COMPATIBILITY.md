# Compatibility

Which upstream versions the adapters are built on, what the reference stacks
were verified to do against each other, and what was found on the way.

Everything here is about the reference stacks. It makes no statement about
any library that consumes the images.

## Pinned upstreams

| Adapter | Upstream | Pinned | Pin | Engine |
|---------|----------|--------|-----|--------|
| `opener` | [OpENer](https://github.com/EIPStackGroup/OpENer) | master, v2.3-592 | commit `fb90c9918081c184b1876ce0c893168cf8b5653c`, GitHub archive SHA-256 `b8678978fa0bb436b47ae6e703a3e12b2c4cbd8fc612f8b54ef79171febd699f` | independent, C |
| `eipscanner` | [EIPScanner](https://github.com/nimbuscontrols/EIPScanner) | master, 1.3.0-33 | commit `12c89a57ec2e7449efb1348be52af10be9ef9701`, GitHub archive SHA-256 `3efbb95bff91501328b5899dd635cfee61ec11f59f3ad7609812fb65211ddc63` | independent, C++ |
| `cpppo` | [cpppo](https://github.com/pjkundert/cpppo) | 6.1.0 | PyPI wheel SHA-256 `d0edd1a0c3ab6a7858d9aecd5a6682f73ac2b6df6ab15bb28effffdce2844ef4` (tag commit `88b20c22c9fed40cc19ef8e8d88534906348f06a`); greenery 2.1, sdist SHA-256 `759c3bf40b6fe6ef0a6b373230d07470e0e315f32bcdbaf381901b0d8a6f91d1` | independent, Python |
| `pycomm3` | [pycomm3](https://github.com/ottowayi/pycomm3) | 1.2.16 | PyPI wheel SHA-256 `88e95c70472154ee32233f76af126526db208830e1e803eb9f621c8bd1d8fcd0` (commit `36aeb19b5cb47495df9fd1caa38ce9d2f6d12ea3`) | independent, Python |
| `libplctag` | [libplctag](https://github.com/libplctag/libplctag) | v2.7.3 | commit `1db46c3f3763d9711104dc09f005d0687f0ad2ab`, GitHub archive SHA-256 `80e2a32673fb0a5ee9ac9c30177a06dbdfd7db1cb7927c9c2decf660e25023e1` | independent, C |
| `gologix` | [gologix](https://github.com/danomagnum/gologix) | v0.46.0-beta | commit `fc570de82b8ddae351ca0405342ddc33ae98c09f`, Go module sum `h1:eg2GD7k+u+5r/KZGkpOvnHgmkRhYpHI0kl0voTZ1Vks=` | independent, Go |
| `pylogix` | [pylogix](https://github.com/dmroeder/pylogix) | 1.1.8 | PyPI wheel SHA-256 `6ad22342bde7fc6672fd7ad25e4a3fd5b6f04f803c474f7a8834a8bdd558a4ba` (commit `7c0eb33d297a231eee947f7a4b8fc3096469ce49`) | independent, Python |
| `etherip` | [etherip](https://github.com/ornl-epics/etherip) | main, V1.0-67 | commit `ce0688ae51be5652ec200fbe389667b36a638323`, GitHub archive SHA-256 `35ad2cbb710be5bef6cae0b2441a9397534249ddb33e9ac4e1e377b2e6546c7e` | independent, Java |
| `eiprs` | [eip-rs (rseip)](https://github.com/Joylei/eip-rs) | main, 0.3.1-2 | commit `16e2236afb65acc9c82ebdcfbdcbba72e93b3887`, GitHub archive SHA-256 `92cccb84822056e23ab93a2d200f11ebf7a3c6813648eaf081d653d2961da77b`; crates in `Cargo.lock` | independent, Rust |
| `nodeeip` | [node-ethernet-ip](https://github.com/cmseaton42/node-ethernet-ip) | 2.0.0 | npm integrity `sha512-jGxbu8ifv2qgPzaNKbyFmLaOaefrsg3aVsBWEj3BTWyGSfaVRx/MnkNJuiR/+41GzWgt/LZpYnFGJnAnjO7DCA==` (commit `4743b077abd3cc8826d511acde8f890372826e16`) | independent, TypeScript |
| `lokieip` | [go-ethernet-ip (loki-os)](https://github.com/loki-os/go-ethernet-ip) | master, 2022-12-29 | commit `535f79752f63a4122c37c7f0f9b95ece01a8f7b4`, GitHub archive SHA-256 `4708b8c2f72721682d6adf4719ff2bdcea070d78271d17d078f5a597f2cd5f07`, Go module sum `h1:kkL3XKGDjH1qNF78xvwJ9+lzbCwy5cCQxtkcNnbVurw=` | independent, Go |
| `cbsigma` | [enip (cB-Sigma)](https://github.com/cB-Sigma/enip) | v0.2.1 | commit `49d9fb246a82c8d3cd2d54e31a93b9b12ed642ef`, GitHub archive SHA-256 `6e974f0439fcb09f3a00063b844d9b75724804c9156e1f9cdc003ef892d00c7f`, Go module sum `h1:JOXJPLSjbh2crsM+dPthDDHLEXyYarhEjHLyUPlcK3w=`; lanbcast v0.2.0 | independent, Go |
| `eeip` | [EEIP.NET](https://github.com/rossmann-engineering/EEIP.NET) | master, 1.6.0 | commit `58b91a0c8e30227b1b97a637635d147a2a9655dc`, GitHub archive SHA-256 `8ad4f3e498b6d02b1c65b8fae498100a9f9f90d6f691423e5c80559c4eceff5b` | independent, C# |

OpENer, EIPScanner, etherip, eip-rs, EEIP.NET and go-ethernet-ip (loki-os) are pinned to a commit of
their default branch (no recent release, or none at all). Base images, by
digest: Debian 13 (trixie) slim, Python 3.14.10 slim-trixie, golang 1.27.5,
Rust 1.100.0, Node.js 24.22.3, the Temurin 21.0.13 JRE and .NET 10
(recorded 2026-12-11), Maven 3.9.16 with Temurin 21 (recorded 2026-11-12).

The pins live in the Dockerfiles, the Python adapters' `requirements.txt` and
(OpENer) `adapters/opener/capabilities.json`, and are mirrored in
[versions.yaml](../versions.yaml); `scripts/check-versions.sh` keeps them in
step.

### Upstream check

The **Upstream** workflow (`.github/workflows/upstream.yml`) checks every
day, and on demand, whether each pin is still the latest upstream
(`scripts/latest-upstream.py <adapter>`), and whether the tag of every
digest-pinned base image has moved:

- **Release pins** (libplctag, gologix, cpppo, pycomm3, pylogix, nodeeip,
  cbsigma) are compared with the newest release: git tags of
  libplctag/libplctag and cB-Sigma/enip, PyPI, npm (`ethernet-ip`). Every gologix tag is a pre-release (`v0.46.0-beta`), so
  its newest tag counts as its latest.
- **Default-branch pins** (opener, eipscanner, etherip, eiprs, eeip,
  lokieip) are compared with the head of the default branch: the pin is behind
  when its commit is not the head. The head gets a label of the same form as
  the pin (`git describe` from the newest tag, rseip's crate version, EEIP.NET's
  assembly version plus the commit, a Go pseudo-version), and the newest
  release tag, where there is one, is reported beside it.

Where a pin is behind, the adapter is built on the latest upstream as a
candidate (`make candidate-<adapter> CANDIDATE_VERSION=<latest>
CANDIDATE_SHA=<commit>`) and tested like a release: smoke test, then the
cross-stack self-test against the other stacks at their pins. That happens
once per pin and latest upstream; later runs reuse the result. Every
Dockerfile takes the upstream as `UPSTREAM_VERSION` and `UPSTREAM_SHA`; at
the pin the release build is unchanged (archive SHA-256, `pip
--require-hashes`, `npm ci` with the lock file, `cargo --locked`, `go mod
verify`), any other value takes a candidate path that has no recorded hash
to check and says `candidate build: ...` on stderr. Known bugs of a
candidate's upstream version go in
[tests/known-bugs.tsv](../tests/known-bugs.tsv): a listed case that
fails is recorded as known, so one upstream bug does not hide whether
everything else works.

The pin-vs-latest table (a row per stack, of kind library or commit, and
per base image: where it was looked up, pin, latest, status, candidate
self-test, known bugs) is in the run's Job Summary, and an issue "Upstream
releases: pins behind the latest" is opened or updated while any pin is
behind (with a comment when a new version shows up), and closed once none
is. Nothing is bumped automatically. To bump:
move `UPSTREAM_VERSION` and `UPSTREAM_SHA` in every stage of the
Dockerfile, with the hash of what is fetched (`UPSTREAM_SHA256`, or
`requirements.txt`, `package-lock.json`, `go.mod`/`go.sum`, `Cargo.lock`),
the static `capabilities.json` of opener and libplctag, and
`versions.yaml`; `make validate` checks that they agree. Then `make ci`,
and record the change in this file and in `RELEASE.md`.

## Cross-stack matrix

`make interop` (`scripts/interop.sh`) starts each server image (opener,
cpppo, libplctag, gologix, cbsigma) with its first fixture on a private
Docker network and runs every client image against it, case by case; a case
that names another fixture in `tests/cases.tsv` (`tag-list-structures`:
`logix-structures`; `logix-bool`, `logix-member*`, `logix-program-*`,
`logix-read-only` and `logix-unknown-tag`: `logix-engineering`) runs against a second container of each server that
serves it, and is n/a for the others. A case runs when the client has the
operation and both sides declare the features it needs; otherwise it is n/a,
with the reason in `summary.tsv`. Expected values come from the server's
fixture. A server that a case brings down is restarted, and the crash is
recorded against that case; so is one after an I/O case that left its
connection open (no successful Forward_Close). Every result document is kept
under `reports/interop/` and validated against
`schemas/client-result.schema.json`.

Some declared features do not work between two particular references. These
**known incompatibilities** are listed, each with its reason, the stack at
fault and its source, in
[tests/known-differences.tsv](../tests/known-differences.tsv) (and described in
[CAPABILITIES.md](CAPABILITIES.md)): such a case is recorded `known` and does
not fail the self-test, unless its entry names what is observed (the eighth
column) and the case fails in another way; one that starts passing fails the run, so that its
entry is removed. `reports/interop/results.json` is the run as
[interop-result-v1](../schemas/interop-result-v1.schema.json), with these
outcomes: pass, fail, known-difference, unsupported (n/a: a side does not
declare it), not-tested (the fixture lacks what the case needs). A run with no
pass fails.

Run of 2026-12-30 on linux/arm64, the thirteen references at the pins of
v0.11.0 (those of v0.10.6; images built from this repository, tag `dev`), one
part per server (`ONLY_SERVERS`): **471 cases passed, 0 failed, 60 known
incompatibilities, 1209 n/a.** The run of v0.10.6 (2026-12-24) had 402
passed, 45 known and 814 n/a. New are the eight cases of v0.11.0, and the
cases against cpppo of the clients that need its tag list. `make smoke`: every
adapter, none failed. With the own image built from go-ethernetip v0.21.0 as a
fourteenth stack, the same run had 301 passed, 0 failed, 10 known and 211
n/a for its pairings, among them all eight new cases with itself.

The own image (`ethernetip-interop-otfabric`) is not in the tables. Its run of 2026-12-30 (the Own
stack workflow, run 52776741013) built go-ethernetip v0.22.0 (commit
85829b6) and tested it with the thirteen references of harness v0.11.0,
on linux/amd64 and linux/arm64 with the same outcome of every case: **773
passed, 0 failed, 70 known, 1420 n/a**, `make smoke` 30 passed. Its own
pairings:

| Own image as | pass | known | n/a (unsupported, not tested) |
|---|:-:|:-:|:-:|
| client, against the 13 references | 65 | 4 | 75, 1 |
| server, for the 13 references | 209 | 6 | 129, 4 |
| client and server (itself) | 27 | 0 | 0, 2 |

The run uses the cases of harness v0.11.0, where the wrong element that enip
answers is part of `logix-member-of-element`.

The run of v0.21.0 on harness v0.10.5 (run 51577740394) had 612 passed and 56
known. Its own pairings are those of the v0.20.4 run on harness v0.10.4 (run
49160064357) and the v0.20.3 run on harness v0.10.3 (run 49152664204), which
both had 610 passed and 58 known; the two new passes are rseip's Read Tag and
tag list against the gologix server of harness v0.10.5. Against the v0.20.2
run on harness v0.10.1 (run 48969210239: 595 passed, 55 known, 989 n/a), the new passes are the own client against the gologix
0.45.0-beta server: ListServices, the tag list, and exclusive-owner I/O,
whose known incompatibility (gologix did not answer Forward_Close) is gone. The
v0.20.3 image is the first with the Class 1 timeout multiplier 3. Against the v0.20.0 run
on harness v0.9.4 (591 passed, 54 known), cpppo's Class 3 client also passes
against the own server; cpppo's input-only `io` case is not tested against
it, because the own server's first fixture (`logix`) has no input-only point.

#### Server opener

| Case | eipscanner | cpppo | pycomm3 | libplctag | gologix | pylogix | etherip | eiprs | nodeeip | eeip | lokieip | cbsigma |
|------|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| ListIdentity (TCP) | n/a | pass | pass | n/a | pass | n/a | known | pass | pass | n/a | pass | pass |
| ListIdentity (UDP) | pass | pass | pass | n/a | n/a | pass | known | pass | pass | pass | n/a | pass |
| ListServices | n/a | pass | n/a | n/a | pass | n/a | known | pass | n/a | n/a | pass | n/a |
| Get_Attribute_Single | pass | pass | pass | known | pass | pass | pass | pass | pass | pass | pass | pass |
| Get_Attributes_All (Identity) | pass | pass | pass | known | pass | pass | pass | pass | pass | pass | pass | pass |
| Set_Attribute_Single (assembly data) | pass | pass | pass | known | pass | pass | n/a | pass | pass | pass | pass | pass |
| Error status (unknown attribute) | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass |
| Multiple Service Packet | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Class 3 connected explicit messaging | n/a | pass | pass | pass | pass | n/a | n/a | pass | known | n/a | known | pass |
| identity operation | pass | n/a | n/a | pass | n/a | n/a | n/a | n/a | pass | pass | n/a | n/a |
| Class 1 I/O, exclusive owner | pass | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | pass | n/a | known |
| Class 1 I/O, Large_Forward_Open | pass | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | pass | n/a | n/a |
| Class 1 I/O, input only | pass | pass | n/a | n/a | n/a | n/a | n/a | n/a | n/a | pass | n/a | n/a |
| Forward_Open refusal (connection size) | pass | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | pass | n/a | pass |
| Class 1 I/O, configuration data | pass | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Read Tag (atomic types) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Read Tag Fragmented | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Write Tag | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Write Tag Fragmented (a whole array) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix tag list | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix tag list with structures (templates) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix bit write (Read-Modify-Write) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Read Tag (BOOL) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix member of a nested structure | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix member of an array element | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix program tag, read | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix program tag, write | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix write to a read-only tag refused | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix read of an unknown tag refused | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |

#### Server cpppo

| Case | eipscanner | cpppo | pycomm3 | libplctag | gologix | pylogix | etherip | eiprs | nodeeip | eeip | lokieip | cbsigma |
|------|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| ListIdentity (TCP) | n/a | pass | pass | n/a | pass | n/a | pass | pass | pass | n/a | pass | pass |
| ListIdentity (UDP) | pass | pass | pass | n/a | n/a | pass | pass | pass | pass | pass | n/a | pass |
| ListServices | n/a | pass | n/a | n/a | known | n/a | known | known | n/a | n/a | known | n/a |
| Get_Attribute_Single | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass |
| Get_Attributes_All (Identity) | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass |
| Set_Attribute_Single (assembly data) | pass | pass | pass | pass | pass | pass | n/a | pass | pass | pass | pass | pass |
| Error status (unknown attribute) | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass |
| Multiple Service Packet | pass | pass | n/a | n/a | pass | n/a | n/a | pass | pass | n/a | pass | pass |
| Class 3 connected explicit messaging | n/a | pass | pass | known | pass | n/a | n/a | pass | pass | n/a | pass | pass |
| identity operation | pass | n/a | pass | pass | n/a | pass | pass | n/a | pass | pass | n/a | n/a |
| Class 1 I/O, exclusive owner | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Class 1 I/O, Large_Forward_Open | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Class 1 I/O, input only | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Forward_Open refusal (connection size) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Class 1 I/O, configuration data | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Read Tag (atomic types) | n/a | pass | pass | known | pass | pass | known | pass | pass | n/a | known | pass |
| Logix Read Tag Fragmented | n/a | pass | known | known | n/a | pass | n/a | pass | n/a | n/a | n/a | pass |
| Logix Write Tag | n/a | pass | pass | known | pass | pass | pass | pass | pass | n/a | n/a | pass |
| Logix Write Tag Fragmented (a whole array) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | pass | n/a | n/a | n/a | pass |
| Logix tag list | n/a | n/a | pass | known | known | pass | n/a | pass | pass | n/a | pass | pass |
| Logix tag list with structures (templates) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix bit write (Read-Modify-Write) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Read Tag (BOOL) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix member of a nested structure | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix member of an array element | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix program tag, read | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix program tag, write | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix write to a read-only tag refused | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix read of an unknown tag refused | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |

#### Server libplctag

| Case | eipscanner | cpppo | pycomm3 | libplctag | gologix | pylogix | etherip | eiprs | nodeeip | eeip | lokieip | cbsigma |
|------|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| ListIdentity (TCP) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| ListIdentity (UDP) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| ListServices | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Get_Attribute_Single | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Get_Attributes_All (Identity) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Set_Attribute_Single (assembly data) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Error status (unknown attribute) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Multiple Service Packet | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Class 3 connected explicit messaging | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| identity operation | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Class 1 I/O, exclusive owner | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Class 1 I/O, Large_Forward_Open | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Class 1 I/O, input only | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Forward_Open refusal (connection size) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Class 1 I/O, configuration data | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Read Tag (atomic types) | n/a | pass | known | pass | known | pass | known | pass | pass | n/a | known | pass |
| Logix Read Tag Fragmented | n/a | pass | known | pass | n/a | pass | n/a | pass | n/a | n/a | n/a | pass |
| Logix Write Tag | n/a | pass | known | pass | known | pass | pass | pass | pass | n/a | n/a | pass |
| Logix Write Tag Fragmented (a whole array) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | pass | n/a | n/a | n/a | pass |
| Logix tag list | n/a | n/a | known | pass | pass | pass | n/a | pass | pass | n/a | pass | known |
| Logix tag list with structures (templates) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix bit write (Read-Modify-Write) | n/a | n/a | known | pass | n/a | pass | n/a | pass | pass | n/a | n/a | n/a |
| Logix Read Tag (BOOL) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix member of a nested structure | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix member of an array element | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix program tag, read | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix program tag, write | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix write to a read-only tag refused | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix read of an unknown tag refused | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |

#### Server gologix

| Case | eipscanner | cpppo | pycomm3 | libplctag | gologix | pylogix | etherip | eiprs | nodeeip | eeip | lokieip | cbsigma |
|------|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| ListIdentity (TCP) | n/a | pass | pass | n/a | pass | n/a | pass | pass | pass | n/a | pass | pass |
| ListIdentity (UDP) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| ListServices | n/a | pass | n/a | n/a | pass | n/a | known | pass | n/a | n/a | pass | n/a |
| Get_Attribute_Single | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Get_Attributes_All (Identity) | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass |
| Set_Attribute_Single (assembly data) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Error status (unknown attribute) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Multiple Service Packet | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Class 3 connected explicit messaging | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| identity operation | pass | n/a | pass | pass | n/a | pass | pass | n/a | pass | pass | n/a | n/a |
| Class 1 I/O, exclusive owner | known | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | known | n/a | known |
| Class 1 I/O, Large_Forward_Open | known | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | known | n/a | n/a |
| Class 1 I/O, input only | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Forward_Open refusal (connection size) | known | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | known | n/a | known |
| Class 1 I/O, configuration data | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Read Tag (atomic types) | n/a | pass | pass | pass | pass | pass | known | pass | pass | n/a | known | pass |
| Logix Read Tag Fragmented | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Write Tag | n/a | known | pass | pass | pass | pass | pass | known | pass | n/a | n/a | pass |
| Logix Write Tag Fragmented (a whole array) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix tag list | n/a | n/a | pass | pass | pass | pass | n/a | pass | pass | n/a | pass | pass |
| Logix tag list with structures (templates) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix bit write (Read-Modify-Write) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Read Tag (BOOL) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix member of a nested structure | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix member of an array element | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix program tag, read | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix program tag, write | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix write to a read-only tag refused | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix read of an unknown tag refused | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |

#### Server cbsigma

| Case | eipscanner | cpppo | pycomm3 | libplctag | gologix | pylogix | etherip | eiprs | nodeeip | eeip | lokieip | cbsigma |
|------|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| ListIdentity (TCP) | n/a | pass | pass | n/a | pass | n/a | pass | pass | pass | n/a | pass | pass |
| ListIdentity (UDP) | pass | pass | pass | n/a | n/a | pass | pass | pass | pass | pass | n/a | pass |
| ListServices | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Get_Attribute_Single | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass |
| Get_Attributes_All (Identity) | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass |
| Set_Attribute_Single (assembly data) | pass | pass | pass | pass | pass | pass | n/a | pass | pass | pass | pass | pass |
| Error status (unknown attribute) | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass | pass |
| Multiple Service Packet | pass | pass | n/a | n/a | pass | n/a | n/a | pass | pass | n/a | pass | pass |
| Class 3 connected explicit messaging | n/a | pass | pass | pass | pass | n/a | n/a | pass | pass | n/a | pass | pass |
| identity operation | pass | n/a | pass | pass | n/a | pass | pass | n/a | pass | pass | n/a | n/a |
| Class 1 I/O, exclusive owner | pass | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | pass | n/a | known |
| Class 1 I/O, Large_Forward_Open | pass | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | pass | n/a | n/a |
| Class 1 I/O, input only | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Forward_Open refusal (connection size) | pass | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | pass | n/a | pass |
| Class 1 I/O, configuration data | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Read Tag (atomic types) | n/a | pass | pass | pass | pass | pass | known | pass | pass | n/a | pass | pass |
| Logix Read Tag Fragmented | n/a | pass | pass | pass | n/a | pass | n/a | pass | n/a | n/a | n/a | pass |
| Logix Write Tag | n/a | pass | pass | pass | pass | pass | pass | pass | pass | n/a | n/a | pass |
| Logix Write Tag Fragmented (a whole array) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | pass | n/a | n/a | n/a | pass |
| Logix tag list | n/a | n/a | pass | pass | pass | pass | n/a | pass | pass | n/a | pass | pass |
| Logix tag list with structures (templates) | n/a | n/a | pass | pass | pass | known | n/a | known | pass | n/a | known | pass |
| Logix bit write (Read-Modify-Write) | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Logix Read Tag (BOOL) | n/a | pass | pass | pass | pass | pass | pass | pass | pass | n/a | pass | pass |
| Logix member of a nested structure | n/a | pass | pass | pass | pass | pass | pass | pass | pass | n/a | pass | pass |
| Logix member of an array element | n/a | known | known | known | known | known | known | known | known | n/a | known | known |
| Logix program tag, read | n/a | pass | pass | pass | pass | pass | pass | pass | pass | n/a | pass | pass |
| Logix program tag, write | n/a | pass | pass | pass | pass | pass | pass | pass | pass | n/a | n/a | pass |
| Logix write to a read-only tag refused | n/a | pass | pass | pass | pass | pass | pass | pass | pass | n/a | n/a | pass |
| Logix read of an unknown tag refused | n/a | pass | pass | pass | pass | pass | pass | pass | pass | n/a | pass | pass |

What the cases check: the identity, the name (`@1/1/7`) and the start of
Get_Attributes_All against the fixture; Set_Attribute_Single on the output
assembly, then the input assembly (OpENer's echo) or the output assembly read
back; a non-zero status for attribute 99 of the Identity object;
both replies of a Multiple Service Packet; for Class 1 the Forward_Open
status, at least 10 packets each way (input only: received) at 10 ms RPI, no timeout,
the output echoed into the last input where the fixture echoes (a pattern that
set-attribute did not leave there), Forward_Close status 0, and a Forward_Open
with a wrong size refused; for Logix the values of every scalar tag but the
BOOL, all 300 elements of `Samples`, `Speeds` after writing three elements,
and all of `Samples` written, read back and restored
(`logix-write-fragmented`); a bit of a DINT set and cleared with
Read-Modify-Write, the DINT read after each (`logix-bit-write`); the names of
the tag list (`tag-list`; a server may add a tag `Assembly<instance>` for an
assembly of the fixture), and on
`logix-structures` every tag's name, the dimensions of all but the BOOL array
and each structure tag's type named after its template
(`tag-list-structures`). On `logix-engineering`: a BOOL; members of a nested
structure, by name; members of an array element, with and without an index of
their own; tags of two programs that have one name; a write to one of them,
which the other must not show; a write to a read-only tag, which must be
refused and leave the value; and a non-zero status for an unknown tag. The
status of a refusal is noted, not compared: the servers and 1756-PM020 do not
settle it. Not covered: the value of a structure read as a whole (the clients
report it in different shapes), aliases (no reference server has them) and
arrays of more than one dimension.

So, by feature, verified between at least two independent stacks: ListIdentity
over TCP and UDP, ListServices, Get_Attribute_Single, Set_Attribute_Single,
Get_Attributes_All and the `identity` operation (between most pairs), error
statuses, Multiple Service Packet (EIPScanner, eip-rs, gologix,
node-ethernet-ip, go-ethernet-ip (loki-os) and cbsigma → cpppo; all of them
→ cbsigma too), Class 3 (against
OpENer, cpppo and cbsigma), Class 1 I/O (EIPScanner and EEIP.NET → OpENer,
with Large_Forward_Open, input-only and configuration data; cbsigma → OpENer
and EEIP.NET and EIPScanner → cbsigma; cbsigma → OpENer exchanges data too,
but its case is a known difference for want of a Forward_Close), Logix tag services
(against cpppo, ab_server, gologix and cbsigma, Read Tag Fragmented included;
Write Tag Fragmented of a whole array: rseip → cpppo and ab_server, cbsigma →
cpppo and ab_server), the tag list (libplctag, gologix, pylogix, eip-rs,
node-ethernet-ip and go-ethernet-ip (loki-os) → ab_server 2.7.3; pycomm3,
pylogix, eip-rs, node-ethernet-ip, go-ethernet-ip and cbsigma → cpppo), and the tag
list with templates (pycomm3, libplctag, gologix and
node-ethernet-ip → cbsigma's `logix-structures`, the
structures named after their templates). pycomm3's Logix driver, which opens
with the tag list, runs against cbsigma and cpppo; gologix's reply carries
only names and types, and pycomm3 stops on ab_server, which has no Program Name object (class 0x64).

## Findings

- **cpppo's server ignored the fixture's identity.** `--no-config` disables
  every configuration file, the one given with `--config` included, so cpppo
  served its built-in 1756-L61 identity (serial 7079450, state 255, address
  0.0.0.0). The adapter now loads its generated configuration: the fixture's
  identity, state 3 and the container's address.
- **cpppo (5.2.5 to 6.1.0) packs the UINTs of its ListIdentity reply as signed 16-bit
  integers** (`'h'`): with vendor id 65535 it raises and answers nothing.
  The adapter refuses fixtures with a vendor id, device type or product code
  above 32767 (exit 4); hence it cannot serve the `adapter` fixture.
- **cpppo's simulator signals its whole process group when it stops**: with
  the adapter in the same group, a SIGTERM ended in SIGKILL (exit 137). The
  simulator now runs in a session of its own, and the adapter stops it outside
  the signal handler; SIGTERM gives exit 0 and the `stopped` event.
- OpENer answers 0x14 for an unknown attribute of the Identity object, cpppo
  0x08 (service not supported).
- EIPScanner reports a refused Forward_Open only in its log; the adapter
  reports it as `refused` with status -1.

### cB-Sigma enip v0.2.0

Found with the `cbsigma` adapter (v0.8.0), each in a cross-stack run and a
capture of the target, reproduced with enip's own client and server, and
reported upstream. All eight are fixed in enip v0.2.1 (pinned since v0.8.2);
their entries are gone from `tests/known-differences.tsv`. The scanner still
sends no Forward_Close when it closes an I/O connection (documented upstream
as not yet done): the `cbsigma ->` I/O cases stay known differences.

| Upstream issue | Tracking | What |
|---|---|---|
| [cB-Sigma/enip#1](https://github.com/cB-Sigma/enip/issues/1) | [#18](https://github.com/otfabric/ethernetip-interop/issues/18) | The identity revision is fixed at 33.11 (ListIdentity, Identity attribute 4) |
| [cB-Sigma/enip#2](https://github.com/cB-Sigma/enip/issues/2) | [#19](https://github.com/otfabric/ethernetip-interop/issues/19) | Message Router and Connection Manager paths with 16-bit logical segments get 0x16 (EIPScanner) |
| [cB-Sigma/enip#3](https://github.com/cB-Sigma/enip/issues/3) | [#20](https://github.com/otfabric/ethernetip-interop/issues/20) | Forward_Close of a Class 1 connection is answered 0x01 / 0x0107 (server); the scanner sends none (documented upstream as not yet done) |
| [cB-Sigma/enip#4](https://github.com/cB-Sigma/enip/issues/4) | [#21](https://github.com/otfabric/ethernetip-interop/issues/21) | Tag names are matched with case (gologix sends them in lower case) |
| [cB-Sigma/enip#5](https://github.com/cB-Sigma/enip/issues/5) | [#22](https://github.com/otfabric/ethernetip-interop/issues/22) | Unconnected_Send with an empty route is refused 0x01 / 0x0312 (rseip) |
| [cB-Sigma/enip#6](https://github.com/cB-Sigma/enip/issues/6) | [#23](https://github.com/otfabric/ethernetip-interop/issues/23) | ListIdentity reports 0.0.0.0 and port 44818 as the socket address (pylogix drops it) |
| [cB-Sigma/enip#7](https://github.com/cB-Sigma/enip/issues/7) | [#24](https://github.com/otfabric/ethernetip-interop/issues/24) | Read Template at the end of a definition answers success with no data; pylogix loops (also pylogix's fault) |
| [cB-Sigma/enip#8](https://github.com/cB-Sigma/enip/issues/8) | [#27](https://github.com/otfabric/ethernetip-interop/issues/27) | The Class 1 inactivity timer is reset only by a new O->T CIP sequence count; an originator repeating it for unchanged data (go-ethernetip) is dropped after a few packets |

### cB-Sigma enip v0.2.1

Found with the `logix-engineering` fixture (v0.11.0), with every client that
reads such a tag, enip's own included. Reported as
[cB-Sigma/enip#11](https://github.com/cB-Sigma/enip/issues/11), tracked as
[#89](https://github.com/otfabric/ethernetip-interop/issues/89). enip keeps one element index for a whole path and applies it to the last member
([browse.go](https://github.com/cB-Sigma/enip/blob/49d9fb246a82c8d3cd2d54e31a93b9b12ed642ef/server/browse.go#L436-L488)):
`Axes[1].Cycles` is refused (0xFF / 0x2105), and `Axes[1].Samples[2]` is
answered with success from `Axes[0].Samples[2]`, a write included. The two are
cases of their own (`logix-member-of-element`,
`logix-array-member-of-element`), and each known difference holds only for what
is observed: a refusal for the first, that wrong value for the second. Any
other failure fails the run, and so does a pass, so that the entries go when
enip is fixed.

### gologix

Found with the `gologix` adapter in the cross-stack run of v0.10.3, read in
gologix's source at 4329da0 (0.45.0-beta) and reported upstream. All three
are fixed in 0.46.0-beta, pinned since v0.10.6.

| Upstream issue | Tracking | What |
|---|---|---|
| [danomagnum/gologix#79](https://github.com/danomagnum/gologix/issues/79) | — | A connected Multiple Service Packet leaves out the reply of any service other than Read and Write Tag while its offset table points to it (libplctag's tag list) |
| [danomagnum/gologix#80](https://github.com/danomagnum/gologix/issues/80) | — | Read or Write Tag through Unconnected_Send with a route the router does not know closes the connection instead of answering 0x05 (rseip, before the adapter served the empty route) |
| [danomagnum/gologix#81](https://github.com/danomagnum/gologix/issues/81) | — | Read Tag by the Symbol instance the tag list reports is not resolved (go-ethernet-ip) |

### Own stack

Seen with the own image (`ethernetip-interop-otfabric`) against `cbsigma`:

- `tag-list` reported a structure tag's type as the library's type string
  (`struct 0x100`) rather than the template's name, and an array's type with
  its dimension count (`DWORD[1 dims]`). Fixed in the adapter: the
  type is the element type, and a structure's is its template's name, read
  from the Template object (`Motor`; the built-in STRING is `ASCIISTRING82`,
  as the controller names it).
- With no configuration assembly (`--config 0`) go-ethernetip up to v0.5.0
  left the configuration instance out of the Class 1 path, which cB-Sigma's
  server refuses (0x0315). Every other originator sends it (EEIP.NET,
  eeip.py, python-ethernetip, cB-Sigma's enip; EIPScanner takes the path from
  its caller), and so does go-ethernetip from v0.5.1
  ([otfabric/go-ethernetip#21](https://github.com/otfabric/go-ethernetip/pull/21)).
  The connection now opens, but cB-Sigma's server drops it after a few
  packets: go-ethernetip repeats the CIP sequence count for unchanged data,
  and cB-Sigma resets its timer only on a new one
  ([cB-Sigma/enip#8](https://github.com/cB-Sigma/enip/issues/8), #27). The
  `otfabric -> cbsigma` I/O cases are known differences for that reason.