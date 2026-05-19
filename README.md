# Automated Shell-Based ETL Pipeline

A lightweight automated ETL (Extract, Transform, Load) pipeline built using Bash shell scripting for an Operating Systems course project.

The system continuously monitors a directory for incoming CSV transaction files, cleans and transforms the data, generates summarized reports, secures the outputs, and removes processed raw files automatically.

---

Features

- Continuous file monitoring using a daemon-like watcher
- Automated CSV sanitization and transformation
- Invalid transaction filtering (`ERROR` / `VOID`)
- Date standardization (`DD-MM-YYYY` → `YYYY-MM-DD`)
- Transaction aggregation and daily total calculation
- Secure processed outputs using Linux file permissions
- Automatic cleanup of temporary and raw files
- Modular script architecture

---

Project Structure

```text
Project/
│
├── watcher.sh          # Main daemon/orchestrator
├── sanitizer.sh        # Cleans and filters raw data
├── extractor.sh        # Extracts columns and computes totals
├── cleanup.sh          # Locks files and removes raw data
│
├── test_drops/         # Incoming raw CSV files
├── test_tmp/           # Temporary sanitized files
├── test_processed/     # Final processed outputs
│
├── pipeline.log        # Pipeline execution logs
└── raw_transaction_log.csv
```

---

Pipeline Architecture

```text
Raw CSV File
      ↓
watcher.sh
      ↓
sanitizer.sh
      ↓
extractor.sh
      ↓
cleanup.sh
      ↓
Final Processed Report
```

---

How It Works

1. watcher.sh
Continuously monitors the incoming directory for new files using an infinite loop and `find`.

Responsibilities:
- Detect new CSV files
- Trigger ETL stages sequentially
- Handle errors without crashing the pipeline

---

2. sanitizer.sh
Cleans and transforms incoming raw data using shell pipelines.

Operations:
- Remove corrupted/non-printable characters
- Convert dates to ISO format
- Remove rows containing:
  - `ERROR`
  - `VOID`

Example transformation:

```csv
15-07-2024
```

becomes:

```csv
2024-07-15
```

---

3. extractor.sh
Processes sanitized CSV data using `awk`.

Responsibilities:
- Extract relevant columns:
  - UserID
  - Amount
  - Timestamp
- Calculate transaction totals
- Generate final clean CSV report

Example summary row:

```csv
TOTAL_DAILY_SUM,2051.25,
```

---

4. cleanup.sh
Finalizes and secures processed data.

Responsibilities:
- Apply read-only permissions using:

```bash
chmod 400
```

- Delete original raw files
- Log successful operations

---

Example Input

```csv
UserID,Amount,Date,Status,Extra
U001,500.00,15-07-2024,OK,somedata
U002,ERROR,16-07-2024,ERROR,corrupt@@
U003,1200.50,17-07-2024,OK,moredata
U004,VOID,18-07-2024,VOID,voidrow
U005,350.75,19-07-2024,OK,validdata
```

---

Example Output

```csv
UserID,Amount,Timestamp
U001,500.00,2024-07-15
U003,1200.50,2024-07-17
U005,350.75,2024-07-19
TOTAL_DAILY_SUM,2051.25,
```

---

Running The Project

1. Give Execute Permissions

```bash
chmod +x *.sh
```

---

2. Start The Watcher

```bash
RAW_DIR="./test_drops" PROCESSED_DIR="./test_processed" TEMP_DIR="./test_tmp" LOG_FILE="./pipeline.log" ./watcher.sh
```

---

3. Drop a CSV File Into test_drops

```bash
cp raw_transaction_log.csv test_drops/
```

---

4. Check Processed Output

```bash
cat test_processed/raw_transaction_log.csv_clean.csv
```

---

Technologies Used

- Bash Shell Scripting
- Linux Utilities
  - `awk`
  - `sed`
  - `grep`
  - `find`
  - `chmod`
  - `rm`

---

Operating Systems Concepts Demonstrated

- Daemon/background processes
- Process pipelines
- Inter-process communication
- File system monitoring
- Linux permissions
- Stream processing
- Automation
- Error handling and fault tolerance

---
