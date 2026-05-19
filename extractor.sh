#!/bin/bash


# Enable strict mode
set -euo pipefail

# Argument check: must provide at least the input file
if [ "$#" -lt 1 ]; then
    echo "Usage: $0 <sanitized_temp_file> [processed_output_file]" >&2
    exit 1
fi

INPUT_FILE="$1"

# Dynamically decide the output file path if not provided
# Suffix manipulation extracts the original file name by stripping directories and the '.sanitized' extension
original_basename=$(basename "$INPUT_FILE" .sanitized)
OUTPUT_FILE="${2:-/processed/${original_basename}_clean.csv}"

# Ensure input file exists and is readable
if [ ! -r "$INPUT_FILE" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Sanitized input file '$INPUT_FILE' is not readable or does not exist." >&2
    exit 1
fi

# Ensure output directory is writable
OUTPUT_DIR=$(dirname "$OUTPUT_FILE")
if [ ! -d "$OUTPUT_DIR" ] || [ ! -w "$OUTPUT_DIR" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Processed output directory '$OUTPUT_DIR' is not writable or does not exist." >&2
    exit 1
fi

# ==============================================================================
# AWK EXTRACTION AND AGGREGATION ENGINE
# ==============================================================================
# We use awk to achieve two objectives in a single, high-efficiency scan:
# 1. Parse fields as comma-separated values (FS = ",") and output them as CSV (OFS = ",").
# 2. Extract and print only Column 1 (UserID), Column 2 (Amount), Column 3 (Date -> Timestamp).
# 3. Accumulate Column 2 values to compute the total daily sum.
# 4. Format the final output cleanly with an aggregated footer row.
# ==============================================================================

# Run awk processor
# Exit codes are checked via shell exit status propagation
if ! awk '
    BEGIN {
        # Set input and output field separators to comma
        FS = ",";
        OFS = ",";
    }
    
    NR == 1 {
        # For the first row, output the exact column headers: UserID, Amount, Timestamp
        print "UserID", "Amount", "Timestamp";
    }
    
    NR > 1 {
        # Extract columns: UserID ($1), Amount ($2), Date ($3) as Timestamp
        print $1, $2, $3;
        
        # Accumulate the numerical sum of the transaction Amount
        sum += $2;
    }
    
    END {
        # Format and append the total daily sum row at the end
        # We print it to exactly 2 decimal places to ensure financial correctness and avoid rounding anomalies
        printf "TOTAL_DAILY_SUM,%.2f,\n", sum;
    }
' "$INPUT_FILE" > "$OUTPUT_FILE"; then

    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Extraction program failed for '$INPUT_FILE'" >&2
    exit 1
fi

# Explicit exit code verification
exit_code=$?
if [ "$exit_code" -eq 0 ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') [SUCCESS] Extracted '$INPUT_FILE' -> '$OUTPUT_FILE'"
    exit 0
else
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] Extractor exited with error code $exit_code" >&2
    exit "$exit_code"
fi
