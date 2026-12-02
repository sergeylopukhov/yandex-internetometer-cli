#!/bin/bash
# The build embeds the verified upstream engines below.
export LC_ALL=C
version=0.1.0
format=text
opts=()
while (($#)); do
    case "$1" in
        -h|--help)
            cat <<'HELP'
Яндекс Интернетометр CLI
Usage: yandex-internetometer [--format=json] [--duration SEC] [--streams N] [--protocol auto|http|https]
       yandex-internetometer --version
Measures download, upload, HTTP latency and jitter. Default duration: 10 seconds per transfer.
HELP
            exit 0 ;;
        --version) echo "yandex-internetometer $version"; exit 0 ;;
        --format=json|--json) format=json ;;
        --format=text) format=text ;;
        --duration|--streams|--protocol)
            if [[ -z ${2:-} ]]; then echo "Missing value for $1" >&2; exit 2; fi
            case "$1" in
                --duration) opts+=(--download-time "$2" --upload-time "$2") ;;
                --streams) opts+=(--streams "$2" --upload-streams "$2") ;;
                --protocol) opts+=(--transfer-protocol "$2") ;;
            esac
            shift ;;
        *) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
    esac
    shift
done
for tool in curl jq; do
    command -v "$tool" >/dev/null || { echo "Missing dependency: $tool" >&2; exit 1; }
done
umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/internetometer.XXXXXXXX") || exit 1
worker=
release_files() {
    if [[ -n $worker ]]; then
        kill -TERM "$worker" 2>/dev/null
        wait "$worker" 2>/dev/null
    fi
    find "$work" -depth -delete
}
trap release_files EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
set -o pipefail
base64 -d <<'ENGINE' | tar -xz -C "$work" || exit 1
@ENGINE_DATA@
ENGINE
printf '%s\n' "$version" > "$work/version"
measure() {
    # Keep the worker and all engine descendants in the same process group.
    set +m
    YANDEX_INTERNETOMETER_LIBRARY=1
    YANDEX_INTERNETOMETER_STATE_DIR=$work/state
    YANDEX_INTERNETOMETER_HISTORY_DIR=$work/history
    YANDEX_INTERNETOMETER_VERSION_FILE=$work/version
    YANDEX_INTERNETOMETER_ENGINE=$work/transfer
    YANDEX_INTERNETOMETER_NATIVE_ENGINE=$work/transfer-native
    . "$work/yandex-internetometer"
    # A one-shot desktop measurement has no router history or public-IP field.
    history_append() { :; }
    public_ip() { :; }
    if [[ $(uname -s) == Darwin ]]; then
        resource_sample() { :; }
        choose_streams() {
            if [[ $STREAMS == auto ]]; then EFFECTIVE_STREAMS=4; else EFFECTIVE_STREAMS=$STREAMS; fi
            EFFECTIVE_UPLOAD_STREAMS=$UPLOAD_STREAMS
            if [[ $UPLOAD_STREAMS == auto ]]; then
                EFFECTIVE_UPLOAD_STREAMS=$(awk 'END {print (NR<4?NR:4)}' "$tmpdir/upload.selected")
            fi
        }
    fi
    JSON_MODE=1
    parse_run_args "${opts[@]}"
    validate_settings
    run_test
}
# Keep curl/engine descendants in their own process group for cancellation.
set -m
measure > "$work/result" &
worker=$!
set +m
cancel() {
    kill -TERM -- "-$worker" 2>/dev/null
    exit "$1"
}
trap 'cancel 130' INT
trap 'cancel 143' TERM
if [[ $format == text && -t 2 ]]; then
    printf 'Selecting Yandex CDN server…' >&2
    while kill -0 "$worker" 2>/dev/null; do
        if [[ -s $work/state/result.json ]]; then
            line=$(jq -r '[.phase, (if .current_mbps then ((.current_mbps|tostring) + " Mbps") else "" end)] | join(" ")' "$work/state/result.json")
            printf '\r%-62s' "$line" >&2
        fi
        sleep 0.3
    done
    printf '\r%62s\r' '' >&2
fi
wait "$worker"
status=$?
worker=
trap 'exit 130' INT
trap 'exit 143' TERM
if [[ $status != 0 ]]; then
    jq -r '.error // "Measurement failed"' "$work/result" >&2
    if [[ $format == json && -s $work/result ]]; then jq -c '{ok,error}' "$work/result"; fi
    exit "$status"
fi
if [[ $format == json ]]; then
    jq -ce '{ok,version,timestamp,server,download_mbps,upload_mbps,http_latency_ms:.ping_ms,jitter_ms,transfer_protocol,engine}' "$work/result"
else
    jq -er '"Server        \(.server)\nDownload      \(.download_mbps) Mbps\nUpload        \(.upload_mbps) Mbps\nHTTP latency  \(.ping_ms) ms\nJitter        \(.jitter_ms) ms"' "$work/result"
fi
