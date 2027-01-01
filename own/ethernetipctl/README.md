# Clients against the simulated Logix controller

[ethernetipctl](https://github.com/otfabric/ethernetipctl), OT Fabric's own
command line tool, serves a Rockwell Logix project (L5X) as a simulated
controller. `simulator.sh` runs every client image of this repository that
reads Logix tags against its published image, pinned by digest in the script.
CI runs it on every pull request that is not documentation only, and nightly,
on amd64 and arm64, with the clients built from the commit.

**It is a simulation.** The controller runs no logic, and a result here says
nothing about a physical controller. It is OT Fabric's own stack:
`results.json` records it with `independent: false`. The clients are the
independent side.

```sh
make images
own/ethernetipctl/simulator.sh                     # all clients
own/ethernetipctl/simulator.sh pycomm3 libplctag   # some
VERSION=v0.11.0 own/ethernetipctl/simulator.sh     # the published clients
ADAPTER_IMAGE_ethernetipctl=<image> own/ethernetipctl/simulator.sh
```

The documents of the clients, the events of the controller and `results.json`
are kept in `reports/simulator/`.

## Cases

The project is [`project/plant.L5X`](project/plant.L5X), written for these
tests. What a client wrote is read by a second, independent client too.

| Case | What must hold |
|---|---|
| `simulator.read` | Tags of the controller and of a program, one name in both, a constant, a read-only tag, a member of a structure, and an alias of that member have their values |
| `simulator.no-access` | A tag whose external access is None is not read |
| `simulator.list` | The tag list has the tags of the project, and none without external access |
| `simulator.write` | Writes of a tag, of a member through its alias and of a program tag are done, once each |
| `simulator.read-only` | Writes of a constant and of a tag that is Read Only are refused, and change nothing |
| `simulator.admission` | With `--allow-client`, a client at another address is not served, and the client that is named is |
| `simulator.lost-answer` | A write that the controller did and whose answer is lost is not done again, and not reported as done |

A client without the operation is recorded as unsupported: cpppo and etherip
have no `tag-list`, lokieip no `write-tag`. OpENer has no client; EIPScanner
and EEIP.NET have no Logix tags.

## Known difference

**libplctag repeats a write whose answer is lost** (`simulator.lost-answer`):
it sends the write again over a new connection after 2 s and reports success,
and the controller did it twice. The entry is in the script and covers exactly
that: libplctag, this case, two writes over two connections, reported as done.
Any other outcome fails, and so does the end of this one. It is observed
behaviour of the pinned version, reported as
[libplctag/libplctag#705](https://github.com/libplctag/libplctag/issues/705).

## The pin

The digest is that of the multi-arch index of ethernetipctl 0.19.0. Move it
when a new version changes the simulated controller. No release of this
repository contains or waits for it, and ethernetipctl tests its own code
against the published client images, so neither repository needs a release of
the other to pass.
