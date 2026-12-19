#!/usr/bin/env bash
APP="SafeBackup"
line(){ printf '%s\n' '------------------------------------------------------------'; }
pause_screen(){ echo; read -r -p "Press Enter to continue..." _; }
valid_dir(){
  [[ -n "$1" && -d "$1" && -r "$1" && -x "$1" ]] || { echo "Error: invalid or inaccessible directory."; return 1; }
}
inside(){ [[ "$1" == "$2" || "$1" == "$2/"* ]]; }

create_backup(){
  local src store src_abs store_abs stamp archive
  read -r -p "Source directory: " src
  valid_dir "$src" || return 1
  read -r -p "Backup storage directory [backup_store]: " store
  store="${store:-backup_store}"
  mkdir -p -- "$store" || { echo "Cannot create backup storage."; return 1; }
  valid_dir "$store" || return 1
  src_abs=$(cd "$src" && pwd -P) || return 1
  store_abs=$(cd "$store" && pwd -P) || return 1
  if inside "$store_abs" "$src_abs" || inside "$src_abs" "$store_abs"; then
    echo "Error: source and backup directories must not contain one another."; return 1
  fi
  if [[ -z "$(find "$src_abs" -mindepth 1 -print -quit)" ]]; then
    echo "Warning: source directory is empty."
    read -r -p "Continue? (y/N): " ans
    [[ "$ans" == y || "$ans" == Y ]] || return 0
  fi
  stamp=$(date '+%Y%m%d_%H%M%S')
  archive="$store_abs/${APP}_$stamp.tar.gz"
  tar -czf "$archive" -C "$src_abs" . || { rm -f "$archive"; echo "Backup failed."; return 1; }
  (cd "$store_abs" && sha256sum "$(basename "$archive")" > "$(basename "$archive").sha256") || {
    rm -f "$archive"; echo "Checksum generation failed."; return 1;
  }
  echo "Backup created: $archive"
  echo "Checksum saved: $archive.sha256"
}

list_backups(){
  local store="${1:-backup_store}"
  [[ -d "$store" ]] || { echo "Backup directory not found."; return 1; }
  find "$store" -maxdepth 1 -type f -name 'SafeBackup_*.tar.gz' -printf '%f\n' | sort
}

verify_backup(){
  local archive
  read -r -p "Backup archive path: " archive
  [[ -f "$archive" && -r "$archive" ]] || { echo "Archive not found/readable."; return 1; }
  [[ -f "$archive.sha256" ]] || { echo "Checksum file is missing."; return 1; }
  (cd "$(dirname "$archive")" && sha256sum -c "$(basename "$archive").sha256") || {
    echo "Verification failed."; return 1;
  }
  echo "Verification successful. Backup integrity is OK."
}

safe_listing(){
  local archive="$1" entry
  while IFS= read -r entry; do
    entry="${entry#./}"
    [[ "$entry" != /* ]] || { echo "Unsafe absolute archive path."; return 1; }
    case "/$entry/" in */../*) echo "Unsafe parent-directory archive path."; return 1;; esac
  done < <(tar -tzf "$archive") || return 1
}

restore_backup(){
  local archive dest ans
  read -r -p "Backup archive path: " archive
  [[ -f "$archive" && -r "$archive" ]] || { echo "Archive not found."; return 1; }
  [[ -f "$archive.sha256" ]] || { echo "Checksum file missing."; return 1; }
  (cd "$(dirname "$archive")" && sha256sum -c "$(basename "$archive").sha256") || {
    echo "Restore stopped: checksum verification failed."; return 1;
  }
  safe_listing "$archive" || { echo "Restore stopped: unsafe archive."; return 1; }
  read -r -p "New destination directory (must be empty or not exist): " dest
  [[ -n "$dest" ]] || { echo "Destination cannot be empty."; return 1; }
  if [[ -e "$dest" && ! -d "$dest" ]]; then echo "Destination is not a directory."; return 1; fi
  if [[ -d "$dest" && -n "$(find "$dest" -mindepth 1 -print -quit)" ]]; then
    echo "Destination is not empty. Choose another folder."; return 1
  fi
  echo "Preview of archive contents:"
  tar -tzf "$archive" | head -20
  read -r -p "Restore into $dest? (y/N): " ans
  [[ "$ans" == y || "$ans" == Y ]] || { echo "Restore cancelled."; return 0; }
  mkdir -p -- "$dest" || return 1
  tar -xzf "$archive" -C "$dest" && echo "Restore completed: $dest"
}

backup_details(){
  local archive
  read -r -p "Backup archive path: " archive
  [[ -f "$archive" ]] || { echo "Backup not found."; return 1; }
  line
  echo "Name: $(basename "$archive")"
  echo "Size: $(du -h "$archive" | awk '{print $1}')"
  echo "Modified: $(date -r "$archive" '+%Y-%m-%d %H:%M:%S')"
  echo "Entries: $(tar -tzf "$archive" | wc -l | tr -d ' ')"
  [[ -f "$archive.sha256" ]] && echo "Checksum: Available" || echo "Checksum: Missing"
}

menu(){
  local choice
  while true; do
    clear 2>/dev/null || true
    line
    echo "                 SAFEBACKUP"
    echo " Secure File Backup, Verification & Restore"
    line
    echo "1. Create Backup"
    echo "2. List Backups"
    echo "3. Verify Backup Integrity"
    echo "4. Restore Backup"
    echo "5. View Backup Details"
    echo "6. Exit"
    line
    read -r -p "Enter choice: " choice
    case "$choice" in
      1) create_backup; pause_screen;;
      2) list_backups; pause_screen;;
      3) verify_backup; pause_screen;;
      4) restore_backup; pause_screen;;
      5) backup_details; pause_screen;;
      6) echo "Thank you for using SafeBackup."; break;;
      *) echo "Invalid choice."; pause_screen;;
    esac
  done
}

if [[ "${1:-}" == "--create" ]]; then
  [[ $# -eq 3 ]] || { echo "Usage: $0 --create SOURCE_DIR BACKUP_DIR"; exit 1; }
  valid_dir "$2" || exit 1
  mkdir -p "$3" || exit 1
  s=$(cd "$2" && pwd -P); b=$(cd "$3" && pwd -P)
  if inside "$b" "$s" || inside "$s" "$b"; then echo "Source and backup folders must not contain one another."; exit 1; fi
  stamp=$(date '+%Y%m%d_%H%M%S'); archive="$b/${APP}_$stamp.tar.gz"
  tar -czf "$archive" -C "$s" . || exit 1
  (cd "$b" && sha256sum "$(basename "$archive")" > "$(basename "$archive").sha256") || exit 1
  echo "Backup created: $archive"
else
  menu
fi
