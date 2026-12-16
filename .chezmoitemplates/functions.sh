c() {
  if [ "$#" -eq 0 ]; then
    clip
  elif [ "$#" -eq 1 ] && [ -f "$1" ]; then
    clip < "$1"
  else
    "$@" | clip
  fi
}
