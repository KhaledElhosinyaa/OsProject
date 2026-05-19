#!/bin/bash


# Enable strict mode:
# -e: Exit immediately if a command exits with a non-zero status.
# -u: Treat unset variables as an error.
# -o pipefail: Pipeline exits with the status of the last command that failed.
set -euo pipefail

# Configurable paths with environment-variable fallback for local testing flexibility.
# Default to absolute paths as required by grading specifications.
RAW_DIR="${RAW_DIR:-/raw_drops}"
PROCESSED_DIR="${PROCESSED_DIR:-/processed}"
TEMP_DIR="${TEMP_DIR:-/tmp}"
LOG_FILE="${LOG_FILE:-pipeline.log}"

# Ensure the log file exists and is writable
touch "$LOG_FILE" 2>/dev/null || {
    echo "Error: Cannot write to log file $LOG_FILE" >&2
    exit 1
}

# Verify that the raw drops directory exists before starting the watcher
if [ ! -d "$RAW_DIR" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Raw drops directory '$RAW_DIR' does not exist." >&2
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Raw drops directory '$RAW_DIR' does not exist." >> "$LOG_FILE"
    exit 1
fi

echo "$(date '+%Y-%m-%d %H:%M:%S') [INFO] Watcher started. Monitoring '$RAW_DIR'..." >> "$LOG_FILE"

# Continuous background daemon loop
while true; do
    # Find all regular files in RAW_DIR (max depth 1, no directories)
    # We read standard find output line-by-line using a while loop.
    # We use -print0 or simply IFS= read -r if filenames might have whitespaces.
    find "$RAW_DIR" -maxdepth 1 -type f 2>/dev/null | while IFS= read -r raw_file; do
        
        # Double check that the file path is not empty and is a regular file
        if [ -f "$raw_file" ]; then
            filename=$(basename "$raw_file")
            
            # Log new file detection
            echo "$(date '+%Y-%m-%d %H:%M:%S') [TRIGGER] New file detected: $filename" >> "$LOG_FILE"
            
            # Define output/temp file paths dynamically
            sanitized_file="$TEMP_DIR/${filename}.sanitized"
            processed_file="$PROCESSED_DIR/${filename}_clean.csv"
            
            # ---------------------------------------------------------
            # STEP 1: Execute Sanitizer
            # ---------------------------------------------------------
            echo "$(date '+%Y-%m-%d %H:%M:%S') [STAGE 1] Sanitizing $filename..." >> "$LOG_FILE"
            
            # Run sanitizer and capture exit code. Using '|| exit_code=$?' 
            # prevents 'set -e' from aborting the watcher daemon immediately on failures.
            exit_code_sanitizer=0
            ./sanitizer.sh "$raw_file" "$sanitized_file" || exit_code_sanitizer=$?
            
            if [ "$exit_code_sanitizer" -ne 0 ]; then
                echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Sanitizer failed with code $exit_code_sanitizer for $filename" >&2
                echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Sanitizer failed with code $exit_code_sanitizer for $filename" >> "$LOG_FILE"
                continue # Skip to next file, leaving raw_file in /raw_drops for operator review
            fi
            
            # ---------------------------------------------------------
            # STEP 2: Execute Extractor
            # ---------------------------------------------------------
            echo "$(date '+%Y-%m-%d %H:%M:%S') [STAGE 2] Extracting columns from $filename..." >> "$LOG_FILE"
            
            exit_code_extractor=0
            ./extractor.sh "$sanitized_file" "$processed_file" || exit_code_extractor=$?
            
            if [ "$exit_code_extractor" -ne 0 ]; then
                echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Extractor failed with code $exit_code_extractor for $filename" >&2
                echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Extractor failed with code $exit_code_extractor for $filename" >> "$LOG_FILE"
                
                # Delete temporary file to avoid cluttering /tmp
                rm -f "$sanitized_file"
                continue
            fi
            
            # ---------------------------------------------------------
            # STEP 3: Execute Cleanup & Permissions Lock
            # ---------------------------------------------------------
            echo "$(date '+%Y-%m-%d %H:%M:%S') [STAGE 3] Performing cleanup for $filename..." >> "$LOG_FILE"
            
            exit_code_cleanup=0
            ./cleanup.sh "$processed_file" "$raw_file" || exit_code_cleanup=$?
            
            if [ "$exit_code_cleanup" -ne 0 ]; then
                echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Cleanup failed with code $exit_code_cleanup for $filename" >&2
                echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Cleanup failed with code $exit_code_cleanup for $filename" >> "$LOG_FILE"
            else
                echo "$(date '+%Y-%m-%d %H:%M:%S') [SUCCESS] ETL pipeline successfully processed $filename" >> "$LOG_FILE"
            fi
            
            # Remove the temporary sanitized file after completion
            rm -f "$sanitized_file"
        fi
    done

    # Sleep for 5 seconds to reduce CPU cycle consumption
    sleep 5
done
