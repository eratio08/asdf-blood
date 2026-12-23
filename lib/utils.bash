#!/usr/bin/env bash

set -euo pipefail

GH_REPO="https://github.com/anomalyco/blood"
GH_API="https://api.github.com/repos/anomalyco/blood"

fail() {
	printf 'asdf-blood: %s\n' "$*" >&2
	exit 1
}

blood_host() {
	local host
	host=$(uname -sm)
	case "$host" in
	"Darwin arm64") printf '%s\n' "macos-arm64" ;;
	"Linux x86_64") printf '%s\n' "linux-x86_64" ;;
	"Linux aarch64") printf '%s\n' "linux-arm64" ;;
	*) fail "No prebuilt Blood toolchain for $host." ;;
	esac
}

sort_versions() {
	sed 'h; s/[+-]/./g; s/.p\([[:digit:]]\)/.z\1/; s/$/.z/; G; s/\n/ /' |
		LC_ALL=C sort -t. -k 1,1 -k 2,2n -k 3,3n -k 4,4n -k 5,5n | awk '{print $2}'
}

list_all_versions() {
	local host page response count
	local -a curl_opts=(-fsSL)
	host=$(blood_host)
	page=1
	if [ -n "${GITHUB_API_TOKEN:-}" ]; then
		curl_opts+=(-H "Authorization: Bearer $GITHUB_API_TOKEN")
	fi

	while :; do
		response=$(curl "${curl_opts[@]}" "$GH_API/releases?per_page=100&page=$page")
		count=$(printf '%s' "$response" | jq -er 'if type == "array" then length else error("expected releases array") end')
		printf '%s' "$response" | jq -r --arg host "$host" '
			.[] | select(.draft == false and .prerelease == false)
			| select(.tag_name | test("^v(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)$"))
			| . as $release
			| ($release.tag_name | ltrimstr("v")) as $version
			| select(any(.assets[]; .name == ("blood-" + $version + "-" + $host + ".tar.gz")))
			| select(any(.assets[]; .name == "SHA256SUMS.txt"))
			| $version'
		[ "$count" -eq 100 ] || break
		page=$((page + 1))
	done
}

validate_blood_archive() {
	local archive="$1" entries="$2" details="$3" member line
	tar -tzf "$archive" >"$entries" || fail "Could not inspect release archive."
	while IFS= read -r member || [ -n "$member" ]; do
		member=${member//\\//}
		case "$member" in
		/* | [A-Za-z]:*) fail "Unsafe archive path: $member" ;;
		esac
		case "/$member/" in
		*/../*) fail "Unsafe archive path: $member" ;;
		esac
	done <"$entries"

	tar -tvzf "$archive" >"$details" || fail "Could not inspect release archive entries."
	while IFS= read -r line || [ -n "$line" ]; do
		case "$line" in
		"" | -* | d*) ;;
		*) fail "Release archive contains a non-file entry." ;;
		esac
	done <"$details"
}
