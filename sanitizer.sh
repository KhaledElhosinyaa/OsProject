#!/bin/bash


# Enable strict mode
set -euo pipefail

# Argument check: must provide at least the input file
if [ "$#" -lt 1 ]; then
    echo "Usage: $0 <input_file> [output_file]" >&2
    exit 1
fi

INPUT_FILE="$1"

# Dynamically decide the output file path if not provided
# Standard fallback is a .sanitized file in the system temp directory (/tmp)
OUTPUT_FILE="${2:-/tmp/$(basename "$INPUT_FILE").sanitized}"

# Ensure input file exists and is readable
if [ ! -r "$INPUT_FILE" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Input file '$INPUT_FILE' is not readable or does not exist." >&2
    exit 1
fi

# Ensure output directory is writable
OUTPUT_DIR=$(dirname "$OUTPUT_FILE")
if [ ! -d "$OUTPUT_DIR" ] || [ ! -w "$OUTPUT_DIR" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Output directory '$OUTPUT_DIR' is not writable or does not exist." >&2
    exit 1
fi

# ==============================================================================
# DATA SANITIZATION PIPELINE (Streaming Architecture)
# ==============================================================================
# We stream the file through a highly optimized pipeline of standard OS filters:
#
# 1. sed 's/[^[:print:]]//g'
#    - Removes all non-printable ASCII characters (e.g. byte corruptions, control codes)
#    - [:print:] represents any printable character (letters, numbers, punctuation, spaces)
#
# 2. sed -E 's/\b([0-9]{2})-([0-9]{2})-([0-9]{4})\b/\3-\2-\1/g'
#    - Standardizes date formats from DD-MM-YYYY to YYYY-MM-DD
#    - \b represents word boundaries so we don't accidentally match parts of larger numbers
#    - Groups are captured: \1 (Day), \2 (Month), \3 (Year) and rearranged as \3-\2-\1
#
# 3. grep -F -v "ERROR"
#    - Uses fast fixed-strings search (-F) to filter out (invert-match -v) lines containing "ERROR"
#
# 4. grep -F -v "VOID"
#    - Filters out lines containing "VOID"
# ==============================================================================

# Execute the pipeline with proper I/O redirection
# Errors are caught instantly due to pipefail
if ! cat "$INPUT_FILE" \
    | sed 's/[^[:print:]]//g' \
    | sed -E 's/\b([0-9]{2})-([0-9]{2})-([0-9]{4})\b/\3-\2-\1/g' \
    | grep -F -v "ERROR" \
    | grep -F -v "VOID" > "$OUTPUT_FILE"; then
    
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Sanitization pipeline failed for '$INPUT_FILE'" >&2
    exit 1
fi

# Explicit exit code verification
exit_code=$?
if [ "$exit_code" -eq 0 ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') [SUCCESS] Sanitized '$INPUT_FILE' -> '$OUTPUT_FILE'"
    exit 0
else
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Sanitizer exited with error code $exit_code" >&2
    exit "$exit_code"
fi
