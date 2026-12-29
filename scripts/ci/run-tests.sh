#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/../.." && pwd)"

cd "$REPO_ROOT"

export GIT_AUTHOR_NAME="CI Test"
export GIT_AUTHOR_EMAIL="ci@example.invalid"
export GIT_COMMITTER_NAME="CI Test"
export GIT_COMMITTER_EMAIL="ci@example.invalid"

printf '%s\n' '::group::Check Bash syntax'

while IFS= read -r -d '' script; do
	bash -n "$script"
done < <(
	find . -type f \
		-name '*.sh' \
		-not -path './.git/*' \
		-print0
)

printf '%s\n' '::endgroup::'

shopt -s nullglob
test_scripts=(tests/*.test.sh)

if ((${#test_scripts[@]} == 0)); then
	printf '%s\n' 'ERROR: no test scripts found.' >&2
	exit 1
fi

printf 'Running %d test scripts.\n' "${#test_scripts[@]}"

for test_script in "${test_scripts[@]}"; do
	printf '::group::%s\n' "$test_script"
	bash "$test_script"
	printf '%s\n' '::endgroup::'
done

printf '%s\n' '::group::ShellCheck'

find . -type f \
	-name '*.sh' \
	-not -path './.git/*' \
	-print0 |
	xargs -0 -r shellcheck --severity=error

printf '%s\n' '::endgroup::'
