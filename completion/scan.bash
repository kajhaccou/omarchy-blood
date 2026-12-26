  # Blood emits filenames and routes in C order. Keep Bash's associative
  # array iteration order and let the existing code handle argument choices.
  local -A extra_route_files=() seen=()
  local candidates=()
  local route file next kind records has_nested=0 scan_prefix="$prefix-"
  if (( has_flag )); then scan_prefix=""; fi
  records=$(TAB_BIN="$bin_dir" TAB_PREFIX="$scan_prefix" "$TAB_SCANNER") || return 1
  while IFS=$'\t' read -r kind file route; do
    case $kind in
      R) extra_route_files["$route"]="$bin_dir/$file" ;;
      W) seen["$file"]=1; candidates+=("$file") ;;
      N) has_nested=1 ;;
    esac
  done <<<"$records"
