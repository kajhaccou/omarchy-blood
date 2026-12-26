# The only shell work left is passing words in and reading the answers.
_omarchy_complete() {
  mapfile -t COMPREPLY < <("$TAB_SCANNER" "${COMP_WORDS[@]:1:COMP_CWORD}")
}
