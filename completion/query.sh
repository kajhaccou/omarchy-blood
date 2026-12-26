#!/bin/bash
# Run only the completion function. Never dispatch the typed command.
source "$1" || exit 1
count=$2
shift 2
COMP_WORDS=(omarchy "$@")
COMP_CWORD=$(( ${#COMP_WORDS[@]} - 1 ))
for ((i=0; i<count; i++)); do
  _omarchy_complete
  status=$?
  printf '%s\0' "$status" "${#COMPREPLY[@]}" "${COMPREPLY[@]}"
done
