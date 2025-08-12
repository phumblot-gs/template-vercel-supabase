#!/usr/bin/env bash
set -euo pipefail

# Simple migration helper for Supabase (multi-project workflow)
#
# Features
# - Create a new migration: new <name>
# - Run a migration file against the TEST database using TEST_POSTGRES_URL_NON_POOLING from .env.local
# - Re-run is identical to run (kept for semantics): rerun <file>
# - Delete a draft migration file: delete <file>
# - List draft (uncommitted/modified) migration files: list
# - Interactive selection when <file> is omitted
#
# Notes
# - "Run" uses psql directly so it does NOT mark the migration as applied in Supabase migrations history.
#   This is ideal for iteration. When ready for promotion, you'll apply via `supabase db push`.
# - Ensure your SQL is idempotent for repeated runs (use IF NOT EXISTS, DROP POLICY IF EXISTS, etc.).

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
MIG_DIR="$ROOT_DIR/supabase/migrations"
ENV_LOCAL="$ROOT_DIR/.env.local"

say() { printf "\033[1;34m==>\033[0m %s\n" "$*"; }
err() { printf "\033[1;31m[error]\033[0m %s\n" "$*" 1>&2; }

require_cmd() { command -v "$1" >/dev/null 2>&1 || { err "Commande requise manquante: $1"; exit 1; }; }

open_in_cursor() {
  local file="$1"
  if command -v open >/dev/null 2>&1; then
    if /usr/bin/osascript -e 'id of app "Cursor"' >/dev/null 2>&1; then
      open -a "Cursor" "$file" || open "$file"
    else
      open "$file"
    fi
  else
    printf "%s\n" "$file"
  fi
}

load_test_db_url() {
  local url
  if [[ -f "$ENV_LOCAL" ]]; then
    # shellcheck disable=SC2046
    eval $(grep -E '^[[:space:]]*TEST_POSTGRES_URL_NON_POOLING=' "$ENV_LOCAL" | sed 's/^/export /') || true
  fi
  url="${TEST_POSTGRES_URL_NON_POOLING:-}"
  if [[ -z "$url" ]]; then
    err "Variable TEST_POSTGRES_URL_NON_POOLING introuvable dans $ENV_LOCAL"
    exit 1
  fi
  printf "%s" "$url"
}

list_drafts() {
  # Untracked or modified migration files
  (
    cd "$ROOT_DIR"
    git status --porcelain supabase/migrations | awk '{print $2}'
  )
}

list_recent() {
  # Recent migration files (fallback when no drafts)
  ls -1t "$MIG_DIR"/*.sql 2>/dev/null | sed "s|^$ROOT_DIR/||"
}

pick_file_interactive() {
  local files=("$@")
  if [[ ${#files[@]} -eq 0 ]]; then
    # Bash 3 compatible array fill (no mapfile)
    while IFS= read -r f; do [[ -n "$f" ]] && files+=("$f"); done <<EOF
$(list_drafts)
EOF
  fi
  if [[ ${#files[@]} -eq 0 ]]; then
    # Fallback to recent files if no drafts
    while IFS= read -r f; do [[ -n "$f" ]] && files+=("$f"); done <<EOF
$(list_recent)
EOF
  fi
  if [[ ${#files[@]} -eq 0 ]]; then
    err "Aucun fichier de migration trouvé."
    exit 1
  fi
  say "Sélectionne un fichier de migration:"
  local i=1
  for f in "${files[@]}"; do
    printf "  [%d] %s\n" "$i" "$f"
    i=$((i+1))
  done
  printf "> "
  read -r idx
  if ! [[ "$idx" =~ ^[0-9]+$ ]] || (( idx < 1 || idx > ${#files[@]} )); then
    err "Indice invalide"
    exit 1
  fi
  printf "%s" "${files[idx-1]}"
}

cmd_new() {
  require_cmd supabase
  local name="${1:-}"
  if [[ -z "$name" ]]; then
    err "Usage: $0 new <nom_migration>"
    exit 1
  fi
  say "Création de la migration: $name"
  local out
  out=$(cd "$ROOT_DIR" && supabase migration new "$name")
  say "$out"
  # Extraire le chemin depuis la sortie
  local path
  path=$(echo "$out" | grep -Eo 'supabase/migrations/[^"]+') || true
  if [[ -n "$path" ]]; then
    open_in_cursor "$ROOT_DIR/$path"
    printf "\nChemin: %s\n" "$path"
  fi
}

cmd_run() {
  require_cmd psql
  local file="${1:-}"
  if [[ -z "$file" ]]; then
    file=$(pick_file_interactive)
  fi
  file="$ROOT_DIR/${file#./}"
  [[ -f "$file" ]] || { err "Fichier introuvable: $file"; exit 1; }
  local url
  url=$(load_test_db_url)
  say "Execution de: $file sur TEST (psql)"
  PGPASSWORD="" psql "$url" -v ON_ERROR_STOP=1 -f "$file"
  say "Terminé."
}

cmd_rerun() { cmd_run "$@"; }

cmd_delete() {
  local file="${1:-}"
  if [[ -z "$file" ]]; then
    file=$(pick_file_interactive)
  fi
  file="$ROOT_DIR/${file#./}"
  [[ -f "$file" ]] || { err "Fichier introuvable: $file"; exit 1; }
  say "Supprimer: $file ? [y/N]"
  read -r yn
  if [[ "$yn" == "y" || "$yn" == "Y" ]]; then
    rm -f "$file"
    say "Supprimé: $file"
  else
    say "Annulé."
  fi
}

cmd_list() {
  local files=()
  while IFS= read -r f; do [[ -n "$f" ]] && files+=("$f"); done <<EOF
$(list_drafts)
EOF
  if [[ ${#files[@]} -eq 0 ]]; then
    say "Aucun draft de migration. Fichiers récents:";
    while IFS= read -r f; do [[ -n "$f" ]] && printf " - %s\n" "$f"; done <<EOF
$(list_recent | head -n 10)
EOF
    exit 0
  fi
  say "Migrations en cours (draft):"
  for f in "${files[@]}"; do printf " - %s\n" "$f"; done
}

usage() {
  cat <<USAGE
Usage: $0 <commande> [arguments]

Commandes:
  new <nom>        Crée une nouvelle migration et ouvre le fichier dans Cursor
  run [fichier]    Exécute le fichier SQL sur la base TEST (psql + TEST_POSTGRES_URL_NON_POOLING)
  rerun [fichier]  Alias de run
  delete [fichier] Supprime un fichier de migration draft (menu si omis)
  list             Liste les fichiers de migration non commités/modifiés

Exemples:
  $0 new add_public_test_table
  $0 run supabase/migrations/20250101_add_public_test_table.sql
  $0 delete        # affiche un menu interactif
USAGE
}

main() {
  local cmd="${1:-}"; shift || true
  case "$cmd" in
    new)    cmd_new "$@" ;;
    run)    cmd_run "$@" ;;
    rerun)  cmd_rerun "$@" ;;
    delete) cmd_delete "$@" ;;
    list)   cmd_list ;;
    ""|help|-h|--help) usage ;;
    *) err "Commande inconnue: $cmd"; usage; exit 1 ;;
  esac
}

main "$@"
