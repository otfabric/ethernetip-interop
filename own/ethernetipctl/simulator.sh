#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Every client image with Logix tags against the simulated Logix controller of
# ethernetipctl, OT Fabric's own tool, from its published image: README.md.
#
# Usage: simulator.sh [adapter ...]     default: the Makefile's ADAPTERS
#
# The controller serves project/plant.L5X. Its values are repeated here: a
# project is no fixture of the contract. The documents of the clients, the
# events of the controller and results.json (interop-result-v1) are kept in
# REPORT_DIR/simulator/.
#
# Environment: REGISTRY, VERSION (tag of the client images, default dev),
#              ADAPTER_IMAGE_ethernetipctl (another simulator than the pinned
#              one), VERBOSE=1, REPORT_DIR (default reports).

set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../.." && pwd)"
# shellcheck source=scripts/lib.sh
source "${ROOT}/scripts/lib.sh"

# The published image, by the digest of its multi-arch index: v0.16.0.
export ADAPTER_IMAGE_ethernetipctl="${ADAPTER_IMAGE_ethernetipctl:-ghcr.io/otfabric/ethernetipctl@sha256:9abcd7f99040b464a22a9b88908fde3766e4b00985676b7c34d3028e2b24d024}"
SERVER=ethernetipctl

# A client that sends a write again when its answer is lost: the known
# difference of the case lost-answer, and what shows it.
RESENDS=libplctag
RESENDS_ID=libplctag-ethernetipctl-lost-answer
RESENDS_WHY="libplctag puts a request without an answer back in its queue after 2 s, a write too, sends it again over a new connection and reports success: the controller did the write twice"
RESENDS_URL="https://github.com/libplctag/libplctag/blob/1db46c3f3763d9711104dc09f005d0687f0ad2ab/src/libplctag/protocols/ab/session.c#L2165-L2180"

ADAPTERS=("$@")
[[ ${#ADAPTERS[@]} -gt 0 ]] || read -r -a ADAPTERS <<<"$(make -s -C "${ROOT}" print-adapters)"
require_tools
OUT="${REPORT_DIR:-${ROOT}/reports}/simulator"
rm -rf "${OUT}" && mkdir -p "${OUT}"
trap 'results_abort; cleanup' EXIT
results_open simulator "${OUT}" "VERSION=${VERSION} own/ethernetipctl/simulator.sh ${ADAPTERS[*]}"

# Docker gives a container the address asked for (--ip) only on a network with
# a subnet of the user's: the one that Docker picks is asked for by name.
# Another run can take it in between: then Docker picks again.
SUBNET=""
for _ in 1 2 3 4 5; do
    network_up || exit 2
    SUBNET=$(docker network inspect -f '{{(index .IPAM.Config 0).Subnet}}' "${NETWORK}")
    docker network rm "${NETWORK}" >/dev/null
    docker network create --label "ethernetip-interop.run=${RUN_ID}" --subnet "${SUBNET}" "${NETWORK}" >/dev/null 2>&1 && break
    SUBNET=""
    sleep 1
done
[[ -n "${SUBNET}" ]] || { log "no network with a subnet"; exit 2; }

docker image inspect "$(image_of "${SERVER}")" >/dev/null 2>&1 ||
    "${ROOT}/scripts/retry.sh" docker pull -q "$(image_of "${SERVER}")" >/dev/null || exit 2
docker run --rm "$(image_of "${SERVER}")" version > "${OUT}/simulator-version.txt" || { log "no $(image_of "${SERVER}")"; exit 2; }
log "simulator: $(cat "${OUT}/simulator-version.txt")"
implementation "${SERVER}" <(awk '{print $2}' "${OUT}/simulator-version.txt" | jq -Rc '{upstream: {name: "ethernetipctl", version: ., license: "MIT", independentEngine: false}}')

declare -A CAPS
CLIENTS=()
for a in "${ADAPTERS[@]}"; do
    CAPS[$a]=$(capabilities "$a")
    [[ -n "${CAPS[$a]}" ]] || { log "no capability document from $(image_of "$a")"; exit 2; }
done
has_op() { jq -e --arg o "$2" '.clientOperations | index($o)' <<<"${CAPS[$1]}" >/dev/null 2>&1; }
for a in "${ADAPTERS[@]}"; do
    has_op "$a" read-tag || continue
    CLIENTS+=("$a")
    implementation "$a" <(printf '%s\n' "${CAPS[$a]}")
done
log "clients: ${CLIENTS[*]:-none}"

# simulator [adapter flags...]: a new controller; sets SIM and HOST.
simulator() {
    SIM="sim-${CLIENT}-${RUN_ID}"
    docker rm -f "${SIM}" >/dev/null 2>&1
    docker run -d --name "${SIM}" --network "${NETWORK}" --label "ethernetip-interop.run=${RUN_ID}" \
        --read-only --cap-drop ALL -v "${HERE}/project:/work:ro" "$(image_of "${SERVER}")" \
        adapter --project plant.L5X --listen 0.0.0.0 --format json "$@" >/dev/null || return 1
    local i
    for ((i = 0; i < WAIT_TIMEOUT * 5; i++)); do
        [[ $(events listening) == 0 ]] || { HOST=$(ip_of "${SIM}"); return 0; }
        sleep 0.2
    done
    log "the simulated controller does not listen"; docker logs --tail 20 "${SIM}" >&2
    return 1
}

# events <event>: how many the controller has printed.
events() { docker logs "${SIM}" 2>/dev/null | jq -r --arg e "$1" 'select(.event == $e) | 1' | wc -l | tr -d ' '; }

# op <client> <address or -> <operation> [args...]: one operation; its document in DOC.
op() {
    local client="$1" ip="$2"; shift 2
    local net=(--network "${NETWORK}")
    [[ "${ip}" == - ]] || net+=(--ip "${ip}")
    N=$((N + 1))
    DOC=$(docker run --rm "${net[@]}" --label "ethernetip-interop.run=${RUN_ID}" "$(image_of "${client}")" client "$1" --host "${HOST}" "${@:2}" 2>/dev/null | tail -n 1)
    printf '%s\n' "${DOC}" > "${OUT}/${CLIENT}/${CASE}-${N}.json"
    [[ -z "${VERBOSE:-}" ]] || log "${client}: $* => ${DOC}"
}

# did: the operation succeeded. Some clients report a CIP status beside "ok".
did() { jq -e '.ok and ((.status // 0) == 0)' <<<"${DOC}" >/dev/null 2>&1; }

wrong() { NOTE="$1: $(jq -c 'del(.log)' <<<"${DOC}" 2>/dev/null | cut -c1-300)"; return 1; }

# is <client> <tag> <value>: a new read of the tag gives the value.
is() {
    op "$1" - read-tag --tag "$2"
    did && jq -e --argjson v "$3" '.values == [$v]' <<<"${DOC}" >/dev/null 2>&1 || wrong "$1 reads $2, want $3"
}

write() { op "${CLIENT}" - write-tag --tag "$1" --type DINT --values "$2"; }

# What a client wrote is read by it and by another one.
other() { if [[ "${CLIENT}" == pycomm3 ]]; then echo pylogix; else echo pycomm3; fi; }

need_write() { has_op "${CLIENT}" write-tag || { NOTE="${CLIENT} has no write-tag operation"; return 2; }; }

run_case() {
    local x
    case "$1" in
    read) # controller and program tags, one name in both, a member, an alias of it
        for x in LineSpeed=600 MaxSpeed=1500 Produced=12345 Program:Main.Step=3 Program:Main.LineSpeed=-7 Pump1.Speed=1450 PumpSpeed=1450; do
            is "${CLIENT}" "${x%=*}" "${x#*=}" || return 1
        done ;;
    no-access) # a tag whose external access is None
        op "${CLIENT}" - read-tag --tag Secret
        ! did || wrong "read a tag without external access" ;;
    list)
        has_op "${CLIENT}" tag-list || { NOTE="${CLIENT} has no tag-list operation"; return 2; }
        op "${CLIENT}" - tag-list
        did && jq -e '[.tags[].name] | (["LineSpeed", "MaxSpeed", "Produced", "Pump1", "PumpSpeed", "Range"] - . == []) and (. - ["Secret", "Input", "Stop"] == .)' \
            <<<"${DOC}" >/dev/null 2>&1 || wrong "the list lacks a tag of the project, or has one without access" ;;
    write) # a tag, a member through its alias, a program tag
        need_write || return
        for x in LineSpeed=701=LineSpeed PumpSpeed=1300=Pump1.Speed Program:Main.Step=4=Program:Main.Step; do
            local tag="${x%%=*}" at="${x##*=}" v="${x#*=}"; v="${v%=*}"
            write "${tag}" "${v}"
            did || { wrong "write ${tag}"; return 1; }
            { is "${CLIENT}" "${at}" "${v}" && is "$(other)" "${at}" "${v}"; } || return 1
        done
        x=$(events tag-write)
        [[ "${x}" == 3 ]] || { NOTE="${x} writes in the controller, want 3"; return 1; } ;;
    read-only) # a constant, and a tag whose external access is Read Only
        need_write || return
        for x in MaxSpeed=1500 Produced=12345; do
            write "${x%=*}" 9
            ! did || { wrong "wrote ${x%=*}"; return 1; }
            is "$(other)" "${x%=*}" "${x#*=}" || return 1
        done ;;
    admission) # only the address that is named is let in
        local base="${SUBNET%/*}"; base="${base%.*}"
        simulator --allow-client "${base}.200" || { NOTE="no controller"; return 1; }
        op "${CLIENT}" "${base}.220" read-tag --tag LineSpeed
        ! did || { wrong "a client that is not named was served"; return 1; }
        [[ $(events client-refused) != 0 ]] || { NOTE="no client-refused event"; return 1; }
        op "${CLIENT}" "${base}.200" read-tag --tag LineSpeed
        did && jq -e '.values == [600]' <<<"${DOC}" >/dev/null 2>&1 || wrong "the client that is named" ;;
    lost-answer) # the write was done, the client cannot know, and must not do it again
        need_write || return
        simulator --allow-any-client --scenario faults.yaml || { NOTE="no controller"; return 1; }
        write LineSpeed 702
        local done=no writes conns
        did && done=yes
        writes=$(events tag-write) conns=$(events connected)
        NOTE="${writes} writes in the controller over ${conns} connections; reported as done: ${done}"
        [[ "${writes}-${done}" == 1-no ]] || { [[ "${writes}-${conns}-${done}" == 2-2-yes ]] && RESENT=yes; return 1; } ;;
    esac
}

for CLIENT in "${CLIENTS[@]}"; do
    mkdir -p "${OUT}/${CLIENT}"
    CASE=start
    RESULT_ID=""
    simulator --allow-any-client --scenario scenario.yaml || { fail "${CLIENT}: no simulated controller"; continue; }
    for CASE in read no-access list write read-only admission lost-answer; do
        N=0 NOTE="" RESENT=""
        at "simulator.${CASE}" "${CLIENT}" "${SERVER}"
        run_case "${CASE}"
        rc=$?
        docker logs "${SIM}" > "${OUT}/${CLIENT}/${CASE}-events.jsonl" 2>&1
        known=""
        [[ "${CLIENT}-${CASE}" != "${RESENDS}-lost-answer" ]] || known=yes
        case "${rc}" in
        0)  ok "${CLIENT}: ${CASE}"
            if [[ -n "${known}" ]]; then
                waiver "${RESENDS_ID}" "client@${RESENDS}" "${RESENDS_URL}" false
                at waiver.stale
                fail "${RESENDS_ID} no longer reproduces: remove it"
            fi ;;
        2)  NA=$((NA + 1)); result unsupported "${NOTE}"; log "${CLIENT}: ${CASE}: n/a: ${NOTE}" ;;
        *)  if [[ -n "${known}" && -n "${RESENT}" ]]; then
                KNOWN_N=$((KNOWN_N + 1))
                result known-difference "${RESENDS_WHY} (${NOTE})" "${RESENDS_ID}"
                waiver "${RESENDS_ID}" "client@${RESENDS}" "${RESENDS_URL}" true
                log "${CLIENT}: ${CASE}: known: ${NOTE}"
            else
                fail "${CLIENT}: ${CASE}: ${NOTE}"
            fi ;;
        esac
    done
    stop_server "${SIM}"
done

check_documents_and_close "${OUT}"
finish
