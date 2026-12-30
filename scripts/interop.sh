#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Cross-stack self-test: every client image against every server image, on a
# private Docker network, for the operations both declare.
#
# Usage: interop.sh [adapter ...]     default: the Makefile's ADAPTERS
#
# Each server serves its first fixture (print-capabilities .fixtures[0]), and
# for a case that names another one in tests/cases.tsv, that fixture; the
# expected values come from the fixture in this repository. A case runs
# when the client lists the operations it needs and both sides declare the
# features it needs; otherwise it is recorded as n/a with the reason. Every
# result document is kept under REPORT_DIR/interop/<client>-<server>/, the
# outcome of every case in summary.tsv, the matrix in summary.md and the run in
# results.json (interop-result-v1: a run with no pass, or with a known
# incompatibility that no longer reproduces, fails). The documents are checked
# against schemas/ before results.json is written, as the scenario
# harness.documents, and results.json after.
#
# These results are about the stacks of the images it runs: the references,
# and an image named by ADAPTER_IMAGE_<adapter> (scripts/lib.sh), never a
# consumer's test code.
#
# Environment: REGISTRY, VERSION (image tag, default dev), VERBOSE=1,
#              REPORT_DIR (default reports), ONLY_SERVERS (the servers to run
#              against, default all of the adapters: parts of a run can go in
#              parallel, each with its own REPORT_DIR).

set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=scripts/lib.sh
source "${SCRIPT_DIR}/lib.sh"

ADAPTERS=("$@")
[[ ${#ADAPTERS[@]} -gt 0 ]] || read -r -a ADAPTERS <<<"$(make -s -C "${ROOT}" print-adapters)"
require_tools
OUT="${REPORT_DIR:-${ROOT}/reports}/interop"
rm -rf "${OUT}" && mkdir -p "${OUT}"
SUMMARY="${OUT}/summary.tsv"
printf 'client\tserver\tcase\tfeature\toutcome\tnote\n' > "${SUMMARY}"
trap 'results_abort; cleanup' EXIT
results_open interop "${OUT}" "${ONLY_SERVERS:+ONLY_SERVERS='${ONLY_SERVERS}' }VERSION=${VERSION} scripts/interop.sh ${ADAPTERS[*]}"
network_up

declare -A CAPS UPSTREAM
SERVERS=() CLIENTS=()
for a in "${ADAPTERS[@]}"; do
    CAPS[$a]=$(capabilities "$a")
    [[ -n "${CAPS[$a]}" ]] || { log "no capability document from $(image_of "$a")"; exit 2; }
    UPSTREAM[$a]=$(jq -r '.upstream.version' <<<"${CAPS[$a]}")
    implementation "$a" <(printf '%s\n' "${CAPS[$a]}")
    [[ -n "${ONLY_SERVERS:-}" && " ${ONLY_SERVERS} " != *" $a "* ]] ||
        { jq -e '.roles.server' <<<"${CAPS[$a]}" >/dev/null && SERVERS+=("$a"); }
    jq -e '.roles.client' <<<"${CAPS[$a]}" >/dev/null && CLIENTS+=("$a")
done
log "servers: ${SERVERS[*]:-none}; clients: ${CLIENTS[*]:-none}"
log "upstreams: $(for a in "${ADAPTERS[@]}"; do printf '%s %s; ' "$a" "${UPSTREAM[$a]}"; done)"

# The cases: tests/cases.tsv.
CASES=()
while IFS=$'\t' read -r id feature ops cfeat sfeat cfx; do
    [[ -z "${id}" || "${id}" == \#* ]] && continue
    [[ "${cfeat}" == - ]] && cfeat=""
    [[ "${sfeat}" == - ]] && sfeat=""
    [[ "${cfx:-}" == - ]] && cfx=""
    CASES+=("${id}|${feature}|${ops}|${cfeat}|${sfeat}|${cfx:-}")
done < "${ROOT}/tests/cases.tsv"

has_feature() { jq -e --arg f "$2" --arg k "$3Features" '.[$k][$f] == true' <<<"${CAPS[$1]}" >/dev/null 2>&1; }
has_op() { jq -e --arg o "$2" '.clientOperations | index($o)' <<<"${CAPS[$1]}" >/dev/null 2>&1; }

# The clients whose Logix operations need the tag list before any tag service
# (pycomm3's LogixDriver opens with it; go-ethernet-ip (lokieip) reads tags by
# their instance in it), so they need tagList from the server. The other
# clients that read the tag list (tag-list) do not need it to read or write a
# tag.
TAG_LIST_FIRST="pycomm3 lokieip"

# why_not <client> <server> <ops> <client features> <server features>: the
# reason a case does not apply, or nothing.
why_not() {
    local c="$1" s="$2" x f
    for x in $3; do has_op "$c" "$x" || { echo "${c} has no ${x} operation"; return; }; done
    for f in $4; do has_feature "$c" "$f" client || { echo "${c} (client) lacks ${f}"; return; }; done
    for f in $5; do
        case "$f" in
        logix)
            has_feature "$s" logixTags server || { echo "${s} (server) lacks logixTags"; return; }
            if [[ " ${TAG_LIST_FIRST} " == *" ${c} "* ]] && ! has_feature "$s" tagList server; then
                echo "${c} uploads the tag list first; ${s} (server) lacks tagList"; return
            fi ;;
        identity)
            # pycomm3's identity is get_module_info: Unconnected_Send to slot 0;
            # EIPScanner's is Get_Attributes_All of the Identity object.
            # Either way the Identity object answers Get_Attributes_All.
            has_feature "$s" getAttributesAll server || { echo "${s} (server) lacks getAttributesAll"; return; }
            if has_feature "$c" unconnectedSend client; then
                has_feature "$s" unconnectedSend server || { echo "${c} routes it (Unconnected_Send); ${s} (server) lacks unconnectedSend"; return; }
            else
                has_feature "$s" getAttributesAll server || { echo "${s} (server) lacks getAttributesAll"; return; }
            fi ;;
        *) has_feature "$s" "$f" server || { echo "${s} (server) lacks ${f}"; return; } ;;
        esac
    done
}

# Known incompatibilities between reference stacks: "client<TAB>server<TAB>case<TAB>reason"
# lines of tests/known-differences.tsv, and known bugs of the upstream versions
# under test (candidate builds): "adapter<TAB>version<TAB>client<TAB>server<TAB>case<TAB>reason"
# lines of tests/known-bugs.tsv. A listed case that fails is recorded
# "known" with the reason and does not fail the self-test; one that passes is
# recorded "pass" and fails the run: the entry is stale.
KNOWN="${ROOT}/tests/known-differences.tsv"
KNOWN_BUGS="${ROOT}/tests/known-bugs.tsv"
# An entry with an eighth column holds only for a failure whose note contains
# that text: any other failure of the case is a failure.
# known_reason prints "<waiver id>\t<scope>\t<evidence>\t<reason>".
known_reason() {
    local reason=""
    known_observed "$@" || return 0
    [[ -f "${KNOWN}" ]] && reason=$(awk -F'\t' -v c="$1" -v s="$2" -v k="$3" -v OFS='\t' '!/^#/ && $1 == c && $2 == s && $3 == k {print $5, $6, $7, $4; exit}' "${KNOWN}")
    [[ -z "${reason}" && -f "${KNOWN_BUGS}" ]] && reason=$(awk -F'\t' -v c="$1" -v s="$2" -v k="$3" \
        -v cv="${UPSTREAM[$1]}" -v sv="${UPSTREAM[$2]}" '
        !/^#/ && NF >= 6 && (($1 == c && $2 == cv) || ($1 == s && $2 == sv)) \
            && ($3 == "*" || $3 == c) && ($4 == "*" || $4 == s) && ($5 == "*" || $5 == k) {
            printf "%s-%s-%s\t%s\t%s\tknown bug of %s %s: %s\n", $1, $2, k, $1, $7, $1, $2, $6; exit
        }' "${KNOWN_BUGS}")
    [[ -z "${reason}" ]] || echo "${reason}"
}

# known_observed <client> <server> <case>: false when the case failed (RC, NOTE)
# in another way than its entry of tests/known-differences.tsv observes.
known_observed() {
    local want
    [[ "${RC}" == 1 && -f "${KNOWN}" ]] || return 0
    want=$(awk -F'\t' -v c="$1" -v s="$2" -v k="$3" '!/^#/ && $1 == c && $2 == s && $3 == k {print $8; exit}' "${KNOWN}")
    [[ "${NOTE}" == *"${want}"* ]]
}

# waiver_ran <known_reason line> <true|false: it reproduced>: a waiver that
# reproduced for one pairing stays reproduced.
declare -A WAIVERS
waiver_ran() {
    local id="${1%%$'\t'*}"
    [[ "${WAIVERS[${id}]:-}" == *$'\t'true ]] || WAIVERS[${id}]="$1"$'\t'"$2"
}

# op <args...>: runs one client operation of CLIENT against HOST, keeps the
# document as <case>-<n>.json and sets DOC and CODE.
op() {
    N=$((N + 1))
    DOC=$(run_client "${CLIENT}" "$1" --host "${HOST}" "${@:2}"); CODE=$?
    printf '%s\n' "${DOC}" > "${DIR}/${CASE}-${N}.json"
    [[ -n "${VERBOSE:-}" ]] && log "${CLIENT} -> ${SERVER}: $* => exit ${CODE} ${DOC}"
    return 0
}

# expect <jq filter on DOC, with $fx the fixture>: the case fails unless it holds.
expect() {
    if [[ "${CODE}" != 0 ]] || ! jq -e --argjson fx "${FX}" "$1" <<<"${DOC}" >/dev/null 2>&1; then
        NOTE="exit ${CODE}: $(jq -c 'del(.log)' <<<"${DOC}" 2>/dev/null | cut -c1-300)"
        return 1
    fi
}

# read_failure: after a read that expect failed, puts in NOTE which failure it
# is: "refused: " (an answer with an error status and no value) or "wrong
# value: " (success with other data). Anything else keeps its note, so that an
# entry of known-differences.tsv that names one of the two does not cover it.
read_failure() {
    [[ "${CODE}" == 0 ]] || return 0
    if jq -e '.ok and .status == 0' <<<"${DOC}" >/dev/null 2>&1; then
        NOTE="wrong value: ${NOTE}"
    elif jq -e '.ok and (.status | type) == "number" and ((.values // []) | map(select(. != null)) == [])' <<<"${DOC}" >/dev/null 2>&1; then
        NOTE="refused: ${NOTE}"
    fi
}

hex_le() { local v=$1 n=$2 i out=""; for ((i = 0; i < n; i++)); do out+=$(printf '%02x' $(((v >> (8 * i)) & 255))); done; echo "${out}"; }
hex_str() { printf '%s' "$1" | od -An -tx1 | tr -d ' \n'; }
repeat_hex() { local out="" i; for ((i = 0; i < $2; i++)); do out+="$1"; done; echo "${out}"; }

run_case() {
    local id="$1"
    local name name_hex vendor
    name=$(jq -r '.identity.productName' <<<"${FX}")
    name_hex=$(printf '%02x' "${#name}")$(hex_str "${name}")
    vendor=$(jq -r '.identity.vendorId' <<<"${FX}")
    local out_inst out_size in_inst in_size cfg_inst io_inst
    out_inst=$(jq -r '[.assemblies[] | select(.kind == "output")][0].instance // empty' <<<"${FX}")
    out_size=$(jq -r '[.assemblies[] | select(.kind == "output")][0].size // empty' <<<"${FX}")
    in_inst=$(jq -r '[.assemblies[] | select(.kind == "input")][0].instance // empty' <<<"${FX}")
    in_size=$(jq -r '[.assemblies[] | select(.kind == "input")][0].size // empty' <<<"${FX}")
    cfg_inst=$(jq -r '[.assemblies[] | select(.kind == "config")][0].instance // 0' <<<"${FX}")
    local cfg_size
    cfg_size=$(jq -r '[.assemblies[] | select(.kind == "config")][0].size // 0' <<<"${FX}")
    io_inst=$(jq -r '[.assemblies[] | select(.kind == "input-only")][0].instance // empty' <<<"${FX}")
    # Each client writes its own pattern, so that a value left by another
    # client cannot pass for its own.
    local pat
    pat=$(printf '%02x' $(( $(cksum <<<"${CLIENT}" | cut -d' ' -f1) % 200 + 20 )))
    case "${id}" in
    list-identity-tcp | list-identity-udp)
        op list-identity --transport "${id#list-identity-}"
        expect '.ok and (.identity | .productName == $fx.identity.productName and .productCode == $fx.identity.productCode
            and .serialNumber == $fx.identity.serialNumber and .revision == $fx.identity.revision
            and (.vendorId == null or .vendorId == $fx.identity.vendorId))' ;;
    list-services)
        op list-services
        expect '.ok and (.services | length == 1) and .services[0].name == "Communications"' ;;
    get-attribute)
        op get-attribute --class 1 --instance 1 --attribute 7
        expect ".ok and .status == 0 and .data == \"${name_hex}\"" ;;
    get-attributes-all)
        local rev major minor
        rev=$(jq -r '.identity.revision' <<<"${FX}"); major=${rev%.*}; minor=${rev#*.}
        local prefix serial
        prefix=$(hex_le "${vendor}" 2)$(hex_le "$(jq -r '.identity.deviceType' <<<"${FX}")" 2)$(hex_le "$(jq -r '.identity.productCode' <<<"${FX}")" 2)$(printf '%02x%02x' "${major}" "${minor}")
        serial=$(hex_le "$(jq -r '.identity.serialNumber' <<<"${FX}")" 4)
        op get-attributes-all --class 1 --instance 1
        expect ".ok and .status == 0 and (.data | startswith(\"${prefix}\")) and (.data | contains(\"${serial}${name_hex}\"))" ;;
    set-attribute)
        [[ -n "${out_inst}" ]] || { NOTE="the fixture has no output assembly"; return 2; }
        local data
        data=$(repeat_hex "${pat}" "${out_size}")
        op set-attribute --class 4 --instance "${out_inst}" --attribute 3 --data "${data}"
        expect '.ok and .status == 0' || return 1
        if jq -e '.echoOutputToInput' <<<"${FX}" >/dev/null; then
            op get-attribute --class 4 --instance "${in_inst}" --attribute 3      # echoed to the input
        else
            op get-attribute --class 4 --instance "${out_inst}" --attribute 3     # read back
        fi
        expect ".ok and .status == 0 and .data == \"${data}\"" ;;
    error-status)
        op get-attribute --class 1 --instance 1 --attribute 99
        expect '.ok and .status != 0' || return 1
        NOTE="status 0x$(printf '%02x' "$(jq -r '.status' <<<"${DOC}")")" ;;
    multiple-get)
        op multiple-get --path @1/1/1 --path @1/1/7
        expect ".ok and (.replies | length == 2) and .replies[0].status == 0 and .replies[0].data == \"$(hex_le "${vendor}" 2)\"
            and .replies[1].status == 0 and .replies[1].data == \"${name_hex}\"" ;;
    class3)
        op get-attribute --class 1 --instance 1 --attribute 7 --connected
        expect ".ok and .status == 0 and .data == \"${name_hex}\"" ;;
    identity)
        op identity
        # The name, and the product code where the document has one
        # (node-ethernet-ip's module has neither code nor vendor).
        expect '.ok and ((.identity // {}) as $i | (.module // {}) as $m
            | ($i.productName // $m.product_name // $m.name) == $fx.identity.productName
            and (($i.productCode // $m.product_code) | . == null or . == $fx.identity.productCode))' ;;
    io-exclusive-owner | io-large)
        [[ -n "${out_inst}" && -n "${in_inst}" ]] || { NOTE="the fixture has no output or input assembly"; return 2; }
        # Not the pattern set-attribute left in the assembly: the echo must
        # come from this connection's output.
        local data extra=() n=1
        [[ "${id}" == io-large ]] && extra=(--large) n=2
        data=$(repeat_hex "$(printf '%02x' $((16#${pat} + n)))" "${out_size}")
        op io --config "${cfg_inst}" --output "${out_inst}" --input "${in_inst}" --output-size "${out_size}" \
            --input-size "${in_size}" --rpi-ms 10 --duration-ms 1500 --output-data "${data}" "${extra[@]}"
        local echo_check="true"
        jq -e '.echoOutputToInput' <<<"${FX}" >/dev/null && echo_check=".lastInput == \"${data}\""
        expect ".ok and .forwardOpen.status == 0 and .sent >= 10 and .received >= 10 and (.timedOut | not)
            and .forwardClose.status == 0 and (.lastInput | length) == $((in_size * 2)) and ${echo_check}" ;;
    io-input-only)
        [[ -n "${io_inst}" && -n "${in_inst}" ]] || { NOTE="the fixture has no input-only connection point"; return 2; }
        op io --config "${cfg_inst}" --output "${io_inst}" --input "${in_inst}" --output-size 0 \
            --input-size "${in_size}" --rpi-ms 10 --duration-ms 1000
        expect '.ok and .forwardOpen.status == 0 and .received >= 10 and (.timedOut | not)' ;;
    io-refused)
        [[ -n "${out_inst}" && -n "${in_inst}" ]] || { NOTE="the fixture has no output or input assembly"; return 2; }
        op io --config "${cfg_inst}" --output "${out_inst}" --input "${in_inst}" --output-size $((out_size - 1)) \
            --input-size "${in_size}" --rpi-ms 10 --duration-ms 100
        expect '.ok and (.forwardOpen.status != 0 or .forwardOpen.refused == true)' || return 1
        NOTE="forwardOpen $(jq -c '.forwardOpen' <<<"${DOC}")" ;;
    io-config-data)
        [[ "${cfg_inst}" != 0 && -n "${out_inst}" && -n "${in_inst}" ]] || { NOTE="the fixture has no configuration, output or input assembly"; return 2; }
        local cfg
        cfg=$(repeat_hex "$(printf '%02x' $((16#${pat} + 3)))" "${cfg_size}")
        op io --config "${cfg_inst}" --output "${out_inst}" --input "${in_inst}" --output-size "${out_size}" \
            --input-size "${in_size}" --rpi-ms 10 --duration-ms 500 --config-data "${cfg}"
        expect '.ok and .forwardOpen.status == 0 and .received >= 5 and .forwardClose.status == 0' || return 1
        op get-attribute --class 4 --instance "${cfg_inst}" --attribute 3
        expect ".ok and .status == 0 and .data == \"${cfg}\"" ;;
    logix-read)
        local tags want
        tags=$(jq -r '[.tags[] | select((.count // 1) == 1 and .type != "BOOL") | .name] | join(",")' <<<"${FX}")
        want=$(jq -c '[.tags[] | select((.count // 1) == 1 and .type != "BOOL") | .values]' <<<"${FX}")
        op read-tags --tags "${tags}"
        expect "[.results[] | .values] == ${want} and ([.results[] | (.status // 0) == 0 and .errorText == null] | all)" ;;
    logix-fragmented)
        local tag typ count want
        tag=$(jq -c '[.tags[] | select(.pattern)] | max_by((.count // 1))' <<<"${FX}")
        [[ "${tag}" != null ]] || { NOTE="the fixture has no array tag"; return 2; }
        typ=$(jq -r '.type' <<<"${tag}"); count=$(jq -r '.count' <<<"${tag}")
        want=$(jq -c '[range(.count) as $i | $i * .pattern.multiplier + .pattern.offset]' <<<"${tag}")
        op read-tag --tag "$(jq -r '.name' <<<"${tag}")" --count "${count}" --type "${typ}"
        expect ".status == 0 and .values == ${want}" ;;
    logix-write)
        local tag typ want
        tag=$(jq -c '[.tags[] | select(.pattern and (.type | IN("SINT", "INT", "DINT")))] | min_by(.count)' <<<"${FX}")
        [[ "${tag}" != null ]] || { NOTE="the fixture has no integer array tag"; return 2; }
        typ=$(jq -r '.type' <<<"${tag}")
        want=$(jq -c '[5, 6, 7, (3 * .pattern.multiplier + .pattern.offset)]' <<<"${tag}")
        op write-tag --tag "$(jq -r '.name' <<<"${tag}")" --type "${typ}" --values 5,6,7
        expect '.ok and .status == 0' || return 1
        op read-tag --tag "$(jq -r '.name' <<<"${tag}")" --count 4 --type "${typ}"
        expect ".status == 0 and .values == ${want}" ;;
    logix-write-fragmented)
        # The largest pattern array, whole: more than one request carries
        # (Write Tag Fragmented). Each client writes its own values, reads
        # them back, then writes the fixture's values back for the cases of
        # the next clients.
        local tag name typ count mine orig
        tag=$(jq -c '[.tags[] | select(.pattern and (.type | IN("INT", "DINT")))] | max_by(.count)' <<<"${FX}")
        [[ "${tag}" != null ]] || { NOTE="the fixture has no INT or DINT array tag"; return 2; }
        name=$(jq -r '.name' <<<"${tag}"); typ=$(jq -r '.type' <<<"${tag}"); count=$(jq -r '.count' <<<"${tag}")
        mine=$(jq -c --argjson k "$((16#${pat}))" '[range(.count) as $i | $i * .pattern.multiplier + .pattern.offset + $k]' <<<"${tag}")
        orig=$(jq -c '[range(.count) as $i | $i * .pattern.multiplier + .pattern.offset]' <<<"${tag}")
        op write-tag --tag "${name}" --type "${typ}" --values "$(jq -r 'map(tostring) | join(",")' <<<"${mine}")"
        expect '.ok and .status == 0' || return 1
        op read-tag --tag "${name}" --count "${count}" --type "${typ}"
        expect ".status == 0 and .values == ${mine}" || return 1
        op write-tag --tag "${name}" --type "${typ}" --values "$(jq -r 'map(tostring) | join(",")' <<<"${orig}")"
        expect '.ok and .status == 0' || return 1
        op read-tag --tag "${name}" --count "${count}" --type "${typ}"
        expect ".status == 0 and .values == ${orig}" ;;
    tag-list-structures)
        # Every tag by name, the dimensions of all but the BOOL arrays (Logix
        # holds those in DWORDs, and targets report the dimension in bits or
        # in DWORDs), and each structure tag's type named after its
        # template, which the client reads from the Template object.
        op tag-list
        expect '. as $d | ($fx.templates | map(.name)) as $tn | .ok
            and ([.tags[].name] | sort) == ([$fx.tags[].name] | sort)
            and ([$fx.tags[] | select(.type != "BOOL") | . as $t | [$d.tags[] | select(.name == $t.name) | .dims]
                == [if $t.count == null then [] else [$t.count] end]] | all)
            and ([$fx.tags[] | select(.type | IN($tn[])) | . as $t | [$d.tags[] | select(.name == $t.name) | .type] == [$t.type]] | all)' ;;
    tag-list)
        # Every tag of the fixture once, by name, and no other: a server may
        # hold an assembly's data as a tag Assembly<instance> (cpppo).
        op tag-list
        expect '([$fx.assemblies[] | "assembly\(.instance)"]) as $asm | .ok
            and ([.tags[].name | ascii_downcase | select(IN($asm[]) | not)] | sort) == ([$fx.tags[].name | ascii_downcase] | sort)' ;;
    logix-bit-write)
        # A bit that is 0 in the fixture's DINT: set, then cleared again.
        local tag name bit v
        tag=$(jq -c '[.tags[] | select(.type == "DINT" and (.count // 1) == 1 and .values[0] >= 0)][0]' <<<"${FX}")
        [[ "${tag}" != null ]] || { NOTE="the fixture has no DINT tag"; return 2; }
        name=$(jq -r '.name' <<<"${tag}"); v=$(jq -r '.values[0]' <<<"${tag}")
        for ((bit = 0; (v >> bit) & 1; bit++)); do :; done
        op write-tag --tag "${name}.${bit}" --type BOOL --values 1
        expect '.ok and .status == 0' || return 1
        op read-tag --tag "${name}"
        expect ".status == 0 and .values == [$((v | (1 << bit)))]" || return 1
        op write-tag --tag "${name}.${bit}" --type BOOL --values 0
        expect '.ok and .status == 0' || return 1
        op read-tag --tag "${name}"
        expect ".status == 0 and .values == [${v}]" ;;
    logix-bool)
        # As a number or as a boolean: the clients differ.
        op read-tag --tag Running
        expect '.status == 0 and (.values == [1] or .values == [true])' ;;
    logix-member)
        op read-tag --tag Press.Cycles
        expect '.status == 0 and .values == [$fx.tags[] | select(.name == "Press") | .fields[0].Cycles]' || return 1
        op read-tag --tag Press.Travel.High
        expect '.status == 0 and .values == [$fx.tags[] | select(.name == "Press") | .fields[0].Travel.High]' || return 1
        op read-tag --tag Press.Travel.Enabled
        expect '.status == 0 and (.values == [1] or .values == [true])' || return 1
        op read-tag --tag 'Press.Samples[1]'
        expect '.status == 0 and .values == [$fx.tags[] | select(.name == "Press") | .fields[0].Samples[1]]' ;;
    logix-member-of-element)
        op read-tag --tag 'Axes[1].Cycles'
        expect '.status == 0 and .values == [$fx.tags[] | select(.name == "Axes") | .fields[1].Cycles]' || { read_failure; return 1; }
        op read-tag --tag 'Press.Zones[1].Low'
        expect '.status == 0 and .values == [$fx.tags[] | select(.name == "Press") | .fields[0].Zones[1].Low]' || { read_failure; return 1; } ;;
    logix-array-member-of-element)
        # Apart from logix-member-of-element, so that an answer from another
        # element is not taken for a refusal.
        op read-tag --tag 'Axes[1].Samples[2]'
        expect '.status == 0 and .values == [$fx.tags[] | select(.name == "Axes") | .fields[1].Samples[2]]' && return 0
        read_failure
        local note="${NOTE}"
        if expect '.status == 0 and .values == [$fx.tags[] | select(.name == "Axes") | .fields[0].Samples[2]]'; then
            note="wrong element: success with the value of Axes[0].Samples[2]"
        fi
        NOTE="${note}"
        return 1 ;;
    logix-program-read)
        # Two programs with a tag of one name, and a member in a program.
        local t
        for t in Program:Main.Step Program:Aux.Step; do
            op read-tag --tag "${t}"
            expect ".status == 0 and .values == [\$fx.tags[] | select(.name == \"${t}\") | .values[0]]" || return 1
        done
        op read-tag --tag Program:Main.Drive.Travel.Low
        expect '.status == 0 and .values == [$fx.tags[] | select(.name == "Program:Main.Drive") | .fields[0].Travel.Low]' ;;
    logix-program-write)
        # The tag of the same name in the other program keeps its value.
        local v
        v=$(jq -r '.tags[] | select(.name == "Program:Main.Step") | .values[0]' <<<"${FX}")
        op write-tag --tag Program:Main.Step --type DINT --values "$((v + 16#${pat}))"
        expect '.ok and .status == 0' || return 1
        op read-tag --tag Program:Main.Step
        expect ".status == 0 and .values == [$((v + 16#${pat}))]" || return 1
        op read-tag --tag Program:Aux.Step
        expect '.status == 0 and .values == [$fx.tags[] | select(.name == "Program:Aux.Step") | .values[0]]' || return 1
        op write-tag --tag Program:Main.Step --type DINT --values "${v}"
        expect '.ok and .status == 0' ;;
    logix-read-only)
        op write-tag --tag Recipe --type DINT --values 99
        expect '.ok and .status != 0' || return 1
        local st
        st=$(jq -r '.status' <<<"${DOC}")
        op read-tag --tag Recipe
        expect '.status == 0 and .values == [$fx.tags[] | select(.name == "Recipe") | .values[0]]' || return 1
        NOTE="status ${st}" ;;
    logix-unknown-tag)
        op read-tag --tag Absent
        expect '.ok and .status != 0 and ((.values // []) | map(select(. != null)) == [])' || return 1
        NOTE="status $(jq -r '.status' <<<"${DOC}")" ;;
    *) NOTE="unknown case ${id}"; return 1 ;;
    esac
}

# A case runs against the server's default fixture (.fixtures[0]), or against
# the fixture tests/cases.tsv names for it, in a second container of the same
# server serving that fixture; a server that does not serve it records n/a.
serves() { jq -e --arg f "$2" '.fixtures | index($f)' <<<"${CAPS[$1]}" >/dev/null 2>&1; }
for SERVER in "${SERVERS[@]}"; do
  default=$(jq -r '.fixtures[0]' <<<"${CAPS[${SERVER}]}")
  passes=("${default}")
  for c in "${CASES[@]}"; do
      f="${c##*|}"
      [[ -n "${f}" && "${f}" != "${default}" && " ${passes[*]} " != *" ${f} "* ]] && serves "${SERVER}" "${f}" && passes+=("${f}")
  done
  for fixture in "${passes[@]}"; do
    FX=$(jq -c . "${ROOT}/fixtures/${fixture}/fixture.json")
    sargs=()
    [[ "${fixture}" != "${default}" ]] && sargs=(--fixture "/fixtures/${fixture}/fixture.json")
    name=$(start_server "${SERVER}" "${sargs[@]}")
    if ! wait_ready "${name}"; then
        RESULT_ID=""
        fail "${SERVER} did not become ready (${fixture})"
        continue
    fi
    HOST=$(ip_of "${name}")
    log "server ${SERVER} (${fixture}) at ${HOST}"
    for CLIENT in "${CLIENTS[@]}"; do
        DIR="${OUT}/${CLIENT}-${SERVER}"
        mkdir -p "${DIR}"
        for c in "${CASES[@]}"; do
            IFS='|' read -r CASE feature ops cfeat sfeat cfx <<<"${c}"
            want="${cfx:-${default}}"
            if [[ "${want}" != "${fixture}" ]]; then
                # Recorded once, in the default fixture's pass.
                [[ "${fixture}" == "${default}" ]] && ! serves "${SERVER}" "${want}" || continue
            fi
            N=0 NOTE=""
            RESULT_FEATURE="${feature}"
            at "interop.${CASE}" "${CLIENT}" "${SERVER}"
            reason=""
            [[ "${want}" == "${fixture}" ]] || reason="${SERVER} (server) does not serve the ${want} fixture"
            [[ -n "${reason}" ]] || reason=$(why_not "${CLIENT}" "${SERVER}" "${ops}" "${cfeat}" "${sfeat}")
            if [[ -n "${reason}" ]]; then
                NA=$((NA + 1))
                result unsupported "${reason}"
                printf '%s\t%s\t%s\t%s\tn/a\t%s\n' "${CLIENT}" "${SERVER}" "${CASE}" "${feature}" "${reason}" >> "${SUMMARY}"
                continue
            fi
            run_case "${CASE}"
            rc=$?
            # A server the case brought down is restarted, so that the next
            # clients are not blamed for it; the case fails with the crash.
            if [[ "$(docker inspect --format '{{.State.Running}}' "${name}" 2>/dev/null)" != true ]]; then
                NOTE="the server stopped during the case (exit $(docker inspect --format '{{.State.ExitCode}}' "${name}" 2>/dev/null || echo '?')); ${NOTE}"
                rc=1
                stop_server "${name}"
                name=$(start_server "${SERVER}" "${sargs[@]}")
                wait_ready "${name}" || { RESULT_ID=""; fail "${SERVER} did not become ready again"; break 2; }
                HOST=$(ip_of "${name}")
            fi
            # A Class 1 connection the client left open (it opened, and no
            # Forward_Close succeeded) can hold the target's exclusive owner
            # past the connection's timeout (OpENer does): the server is
            # restarted for the next case and client.
            if [[ "${CASE}" == io-* ]] && jq -e '.forwardOpen.status == 0 and (.forwardClose.status // 0) != 0' <<<"${DOC}" >/dev/null 2>&1; then
                log "${CLIENT} -> ${SERVER}: ${CASE} left its connection open; restarting ${SERVER}"
                stop_server "${name}"
                name=$(start_server "${SERVER}" "${sargs[@]}")
                wait_ready "${name}" || { RESULT_ID=""; fail "${SERVER} did not become ready again"; break 2; }
                HOST=$(ip_of "${name}")
            fi
            RC=${rc}
            known=$(known_reason "${CLIENT}" "${SERVER}" "${CASE}")
            case ${rc} in
            0) ok "${CLIENT} -> ${SERVER}: ${CASE}"; outcome=pass
               [[ -n "${known}" ]] && { waiver_ran "${known}" false; NOTE="listed in known-differences.tsv or known-bugs.tsv but passed: remove the entry; ${NOTE}"; log "${CLIENT} -> ${SERVER}: ${CASE} passed although listed as known"; } ;;
            2) NA=$((NA + 1)); outcome=n/a; result not-tested "${NOTE}" ;;
            *) if [[ -n "${known}" ]]; then
                   KNOWN_N=$((KNOWN_N + 1)); outcome=known; waiver_ran "${known}" true
                   IFS=$'\t' read -r waiver_id _ _ known_text <<<"${known}"
                   result known-difference "${known_text} (${NOTE})" "${waiver_id}"
                   NOTE="${known_text} (${NOTE})"
               else
                   fail "${CLIENT} -> ${SERVER}: ${CASE}: ${NOTE}"; outcome=fail
               fi ;;
            esac
            printf '%s\t%s\t%s\t%s\t%s\t%s\n' "${CLIENT}" "${SERVER}" "${CASE}" "${feature}" "${outcome}" "${NOTE}" >> "${SUMMARY}"
        done
    done
    stop_server "${name}"
  done
done

# ---- the matrix: per server, a row per case, a column per client ----
{
    echo "# Cross-stack self-test"
    echo
    echo "Images: $(for a in "${ADAPTERS[@]}"; do printf '%s ' "$(image_of "$a")"; done)"
    echo
    echo "pass: the case passed; fail: it failed; known: a known incompatibility between the two reference stacks (tests/known-differences.tsv) or a known bug of a candidate upstream version (tests/known-bugs.tsv), reason in the notes; n/a: one side does not declare what the case needs."
    for s in "${SERVERS[@]}"; do
        echo
        echo "## Server ${s}"
        echo
        printf '| Case |'; for c in "${CLIENTS[@]}"; do printf ' %s |' "$c"; done; echo
        printf '|------|'; for c in "${CLIENTS[@]}"; do printf ':-:|'; done; echo
        for c in "${CASES[@]}"; do
            IFS='|' read -r id feature _ <<<"${c}"
            printf '| %s |' "${feature}"
            for cl in "${CLIENTS[@]}"; do
                printf ' %s |' "$(awk -F'\t' -v c="${cl}" -v s="${s}" -v i="${id}" '$1 == c && $2 == s && $3 == i {print $5}' "${SUMMARY}")"
            done
            echo
        done
    done
    echo
    echo "Notes (n/a reasons, known incompatibilities and observed values):"
    echo
    awk -F'\t' 'NR > 1 && $6 != "" {printf "- %s → %s, %s: %s (%s)\n", $1, $2, $3, $6, $5}' "${SUMMARY}"
} > "${OUT}/summary.md"
log "summary: ${OUT}/summary.md"

# ---- a known incompatibility that no longer shows is a stale entry ----
RESULT_FEATURE=""
for id in "${!WAIVERS[@]}"; do
    IFS=$'\t' read -r _ scope evidence _ reproduced <<<"${WAIVERS[${id}]}"
    waiver "${id}" "${scope}" "${evidence}" "${reproduced}"
    if [[ "${reproduced}" != true ]]; then
        at waiver.stale
        fail "${id} no longer reproduces: remove it from tests/known-differences.tsv or tests/known-bugs.tsv"
    fi
done

# ---- the documents against schemas/, as a scenario of results.json ----
check_documents_and_close "${OUT}"

finish
