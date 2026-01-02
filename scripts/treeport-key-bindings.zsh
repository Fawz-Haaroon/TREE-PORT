# ALT-d - Dynamically snap selected files's dataset
__treeport-snapshot() {
  command treeport --snap 2>/dev/null "$1" || \
  command sudo treeport --snap "$1" || \
  echo "treeport snapshot widget quit with a snapshot error.  Check you have the correct permissions to snapshot."; return 1

  local ret=$?
  echo
  return $ret
}

treeport-snapshot-widget() {
  local input_file
  local canonical_path

  # requires an fzf function sourced to work properly
  if [[ $( type "__fsel" 2>/dev/null | grep -q "function" ) -eq 0 ]]
  then
	# need canonical path for a treeport snapshot
    input_file="$(__fsel)"
    [[ -z "$input_file" ]] || canonical_path="$(readlink -f $input_file)"
  else
    canonical_path="$PWD"
  fi

  [[ -z "$canonical_path" ]] || __treeport-snapshot "$filename"

  local ret=$?
  zle reset-prompt
  return $ret

}
zle     -N      treeport-snapshot-widget
bindkey '\ed'   treeport-snapshot-widget

# ALT-m - browse for ZFS snapshots interactively
treeport-lookup-widget() {

  echo
  command treeport -r -R

  local ret=$?
  zle reset-prompt
  return $ret

}
zle     -N		treeport-lookup-widget
bindkey '\em'	treeport-lookup-widget

# ALT-s - select files on ZFS snapshots interactively
__treeport-select() {

  command treeport -s -R | \
  while read item; do
    echo -n "${item}"
  done

  local ret=$?
  echo
  return $ret

}

treeport-select-widget() {
  LBUFFER="${LBUFFER}$(__treeport-select)"
  local ret=$?
  zle reset-prompt
  return $ret
}
zle     -N      treeport-select-widget
bindkey '\es'   treeport-select-widget