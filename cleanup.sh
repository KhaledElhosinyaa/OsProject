#!/bin/bash


# Enable strict mode
set -euo pipefail

# Configurable paths with environment-variable fallback for local testing flexibility
LOG_FILE="${LOG_FILE:-pipeline.log}"

# Argument check: must provide both processed file path and raw file path
if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <processed_file_path> <original_raw_file_path>" >&2
    exit 1
fi

PROCESSED_FILE="$1"
RAW_FILE="$2"

# 1. Verify that the processed file exists before modifying permissions
if [ ! -f "$PROCESSED_FILE" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Processed file '$PROCESSED_FILE' not found for permission locking." >&2
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Processed file '$PROCESSED_FILE' not found for permission locking." >> "$LOG_FILE"
    exit 1
fi

# 2. Change processed file permissions to read-only (chmod 400)
# '400' translates to: Owner = Read, Group = None, Others = None (r--------)
echo "$(date '+%Y-%m-%d %H:%M:%S') [INFO] Setting read-only permissions for: $(basename "$PROCESSED_FILE")" >> "$LOG_FILE"
if ! chmod 400 "$PROCESSED_FILE"; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Failed to set permissions for '$PROCESSED_FILE'" >&2
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Failed to set permissions for '$PROCESSED_FILE'" >> "$LOG_FILE"
    exit 1
fi

# 3. Securely delete the original corrupted raw file using rm -f
# The '-f' (force) flag prevents prompting and ignores non-existent files
raw_filename=$(basename "$RAW_FILE")
if [ -f "$RAW_FILE" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') [INFO] Securely erasing raw file: $raw_filename" >> "$LOG_FILE"
    if ! rm -f "$RAW_FILE"; then
        echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Failed to delete raw file '$RAW_FILE'" >&2
        echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Failed to delete raw file '$RAW_FILE'" >> "$LOG_FILE"
        exit 1
    fi
else
    echo "$(date '+%Y-%m-%d %H:%M:%S') [WARNING] Raw file '$RAW_FILE' was already deleted or does not exist." >> "$LOG_FILE"
fi

# 4. Log the final cleanup action to pipeline.log
echo "$(date '+%Y-%m-%d %H:%M:%S') [CLEANUP] Successfully completed cleanup for $raw_filename" >> "$LOG_FILE"
echo "$(date '+%Y-%m-%d %H:%M:%S') [CLEANUP] Successfully completed cleanup for $raw_filename"
exit 0
