#!/usr/bin/env bash
# Move a directory between the roaming home and machine-local goinfre.
set -euo pipefail
umask 077
export PATH="$PATH:/usr/bin:/bin"

src=${1:?source directory}
dst=${2:?destination directory}
mode=${3:-optional}
case $mode in optional|link|retire) ;; *) exit 2 ;; esac
fail() { printf 'goinfre: %s\n' "$*" >&2; exit 1; }
pending="$src.goinfre-pending"

# Leave unrelated user links alone. Compare the literal path as well, since
# the correct link can dangle the first time this home visits a machine.
correct_link() { [[ -L $src ]] && [[ $src -ef $dst || $(readlink -- "$src") == "$dst" ]]; }
publish() {
  if [[ $mode == retire ]]; then
    if correct_link; then rm -f -- "$src"; fi
  elif ! correct_link; then
    mkdir -p -- "${src%/*}"
    ln -sT -- "$dst" "$src" || correct_link
  fi
}

if [[ ! -e $pending && ! -L $pending ]]; then
  if [[ -L $src ]] && ! correct_link; then
    [[ $mode == optional ]] && exit 0
    fail "unexpected link at $src; both locations were preserved"
  fi
  if [[ ! -e $src && ! -L $src && $mode == optional && ! -e $dst ]]; then exit 0; fi
  if [[ -L $dst || ( -e $dst && ! -d $dst ) ]]; then fail "expected a real directory at $dst"; fi
  if [[ ! -e $src || -L $src ]]; then
    [[ -d $dst ]] || mkdir -p -- "$dst"
    publish
    exit 0
  fi
fi

[[ ! -L $dst && ( ! -e $dst || -d $dst ) ]] || fail "expected a real directory at $dst"
# Serialize real migrations, including two direct Home Manager activations.
exec 9<"${src%/*}"
flock 9
if [[ ! -e $pending && ! -L $pending ]]; then
  if correct_link || [[ $mode == retire && ! -e $src && ! -L $src ]]; then exit 0; fi
  [[ -d $src && ! -L $src ]] || fail "expected a directory at $src"
  mkdir -p -- "$dst"
  [[ ! $src -ef $dst ]] || fail "source and destination name the same directory: $src"

  # Refuse overlapping files with different contents or types before copying.
  # rsync's status reports I/O failures; itemized output reports differences.
  conflicts=$(rsync -rclDni --existing -- "$src/" "$dst/")
  [[ -z $conflicts ]] || fail "conflicting entries in $src and $dst; both were preserved"
  rsync -aHAX --omit-dir-times --ignore-existing -- "$src/" "$dst/"
  changes=$(rsync -rlcpHAXDni -- "$src/" "$dst/")
  [[ -z $changes ]] || fail "copy of $src did not verify; original was preserved"

  # Keep a recoverable original across the rename/link boundary. The marker
  # distinguishes an interrupted migration from an unrelated user directory.
  mkdir -m 700 -- "$pending"
  printf '%s\n' "$dst" > "$pending/destination"
  mv -T -- "$src" "$pending/original"
fi
[[ -d $pending && ! -L $pending && -f $pending/destination &&
   $(cat -- "$pending/destination") == "$dst" ]] || fail "unexpected recovery directory: $pending"
if [[ ! -e $pending/original ]]; then
  # Killed before the rename or after the final removal.
  rm -- "$pending/destination"
  rmdir -- "$pending"
  exec 9<&-
  exec bash "$0" "$src" "$dst" "$mode"
fi
[[ -d $pending/original && ! -L $pending/original ]] || fail "unexpected recovery entry at $pending/original"
if [[ -e $src || -L $src ]]; then
  correct_link || fail "new data appeared at $src; original was preserved in $pending/original"
fi
restore() {
  if [[ ! -e $src && ! -L $src ]]; then
    mv -T -- "$pending/original" "$src"
    rm -- "$pending/destination"
    rmdir -- "$pending"
  fi
}
if ! changes=$(rsync -rlcpHAXDni -- "$pending/original/" "$dst/") || [[ -n $changes ]]; then
  restore
  fail "the source or destination changed during migration of $src; original was preserved"
fi
# A process may still hold the renamed directory (or a file inside it) open.
if ! command -v lsof >/dev/null; then restore; fail "lsof is required to migrate $src"; fi
lsof_status=0
users=$(lsof -t +D "$pending/original" 2>/dev/null) || lsof_status=$?
if [[ -n $users || $lsof_status -gt 1 ]]; then
  restore
  fail "$src is in use; original was preserved"
fi
publish
# Only the directories need write permission to release verified files.
# Changing file modes here would also change any hard links outside the tree.
find "$pending/original" -type d ! -perm -u=w -exec chmod u+w -- {} +
rm -r -- "$pending/original"
rm -- "$pending/destination"
rmdir -- "$pending"
