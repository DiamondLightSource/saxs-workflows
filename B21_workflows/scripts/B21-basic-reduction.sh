#!/bin/sh
# Reduce one B21 SAXS run with `saxs-toolbox b21-reduce`.
#
# Argo replaces the double-brace parameter tags below with their values before
# the script runs. Helm includes this file verbatim (.Files.Get does not render
# templates), so the tags reach Argo unchanged.
#
# Paths for calibration, mask, constants and output-dir may be absolute, or
# relative to the visit directory (e.g. processing/calibration_file_140926.nxs).
set -eu

visitdir="{{workflow.parameters.visitdir}}"
filenumber="{{inputs.parameters.filenumber}}"
calibration="{{workflow.parameters.calibration}}"
mask="{{workflow.parameters.mask}}"
constants="{{workflow.parameters.constants}}"
output_dir="{{workflow.parameters.output-dir}}"
overwrite="{{workflow.parameters.overwrite}}"

fail() {
    echo "ERROR: $*" >&2
    exit 1
}

# Print $1 unchanged if absolute, otherwise prefixed with the visit directory.
in_visit() {
    case "$1" in
        /*) printf '%s\n' "$1" ;;
        *) printf '%s/%s\n' "$visitdir" "$1" ;;
    esac
}

case "$filenumber" in
    '' | *[!0-9]*) fail "filenumber must be a number, got '$filenumber'" ;;
esac
[ -n "$calibration" ] || fail "the calibration parameter is required"
[ -n "$mask" ] || fail "the mask parameter is required"
case "$overwrite" in
    true | false) ;;
    *) fail "overwrite must be 'true' or 'false', got '$overwrite'" ;;
esac

nexus="$visitdir/b21-$filenumber.nxs"
calibration=$(in_visit "$calibration")
mask=$(in_visit "$mask")
if [ -n "$output_dir" ]; then
    output_dir=$(in_visit "$output_dir")
else
    output_dir="$visitdir/processed"
fi
output="$output_dir/b21-${filenumber}_modacor.h5"

set -- b21-reduce \
    --nexus "$nexus" \
    --calibration "$calibration" \
    --mask "$mask" \
    --output "$output" \
    --workdir /tmp
if [ -n "$constants" ]; then
    set -- "$@" --constants "$(in_visit "$constants")"
fi
if [ "$overwrite" = true ]; then
    set -- "$@" --overwrite
fi

echo "Running: saxs-toolbox $*"
exec saxs-toolbox "$@"
