# SafeBackup – Secure File Backup, Verification & Restore System

## Requirements
Linux, Bash, and standard utilities: tar, sha256sum, find, date, du, awk, head, sort, wc.

## Run
```bash
chmod +x main.sh
./main.sh
```
Choose option 1 and enter `samples/source_folder` as source and `backup_store` as backup storage.

Direct backup:
```bash
./main.sh --create samples/source_folder backup_store
```

## Features
- Create timestamped compressed `.tar.gz` backups.
- Generate SHA-256 checksum files.
- List and inspect saved backups.
- Verify backup integrity.
- Preview archive entries and restore after confirmation.
- Restore only to a new or empty destination directory.
- Validate paths and report errors.

## Bash concepts
Variables, functions, local variables, loops, if/else, case, read, file tests, command-line arguments, pipelines, redirection, and utilities including tar, sha256sum, find, date, du, awk, head, sort, wc.

## Project Structure
```
SafeBackup_Bash_Project/
├── main.sh                  # Main program: menu and all backup functions
├── README.md                # Project documentation
├── PROJECT_PROPOSAL.md      # Project proposal
├── samples/
│   └── source_folder/       # Sample files used for testing backups
│       ├── notes.txt
│       ├── project.txt
│       └── docs/readme.txt
├── tests/
│   └── test.sh              # Automated test script
└── report/
    └── SafeBackup_Project_Report.pdf   # Final project report
```

## Safety
The source files are not deleted or modified. Backup storage cannot be inside the source folder. Restore checks the checksum and requires an empty destination. Old backups are not automatically deleted.

## Testing
```bash
bash tests/test.sh
```
## Limitations
SHA-256 detects changes when the checksum file is trustworthy, but does not authenticate the creator. Replacing both archive and checksum can bypass this check. Encryption and cloud backup are not included. The restore destination must be empty.
