#!/usr/bin/env bash

project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit $?
cd "$project_dir" || exit $?

timestamp="$(date +%Y-%m-%d_%H-%M-%S)"
log_file="$project_dir/evidence/hardening_lab_${timestamp}.log"
mkdir -p "$(dirname -- "$log_file")" || exit $?

ANSIBLE_LOG_PATH="$log_file" ansible-playbook -i inventory.ini site.yml "$@"
playbook_status=$?
exit "$playbook_status"
