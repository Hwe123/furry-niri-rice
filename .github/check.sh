#!/usr/bin/env bash
# Syntax check for every tracked shell and Python script.
set -u
fail=0 count=0
while IFS= read -r -d '' f; do
  first="$(head -n1 "$f" | tr -d '\0')"
  case "$first" in
    '#!'*python*) python3 -c 'import ast,sys; ast.parse(open(sys.argv[1],encoding="utf-8").read(), sys.argv[1])' "$f" || fail=1 ;;
    '#!'*bash*|'#!'*/sh|'#!'*'env sh') bash -n "$f" || fail=1 ;;
    *) case "$f" in
         *.sh) bash -n "$f" || fail=1 ;;
         *.py) python3 -c 'import ast,sys; ast.parse(open(sys.argv[1],encoding="utf-8").read(), sys.argv[1])' "$f" || fail=1 ;;
         *) continue ;;
       esac ;;
  esac
  count=$((count+1))
done < <(git ls-files -z)
echo "Проверено скриптов: $count"
((count > 0)) || fail=1
exit "$fail"
