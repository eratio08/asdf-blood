#!/usr/bin/env bash

set -euo pipefail

plugin_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/asdf-blood-test.XXXXXX")
trap 'chmod -R u+w "$tmp" 2>/dev/null || :; rm -rf "$tmp"' EXIT

mkdir -p "$tmp/mock" "$tmp/release" "$tmp/content/std-store"
printf '#!/usr/bin/env bash\nprintf "blood 1.2.3\\n"\n' >"$tmp/content/blood"
chmod +x "$tmp/content/blood"
printf 'sysroot\n' >"$tmp/content/std-store/sysroot.k2"
tar -czf "$tmp/release/blood-1.2.3-linux-x86_64.tar.gz" -C "$tmp/content" .
shasum -a 256 "$tmp/release/blood-1.2.3-linux-x86_64.tar.gz" | awk '{print $1 "  blood-1.2.3-linux-x86_64.tar.gz"}' >"$tmp/release/SHA256SUMS.txt"

cat >"$tmp/mock/uname" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "Linux x86_64"
EOF
cat >"$tmp/mock/curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
out=""
url=""
while [ "$#" -gt 0 ]; do
	case "$1" in
	-o) out="$2"; shift 2 ;;
	-H) shift 2 ;;
	http*) url="$1"; shift ;;
	*) shift ;;
	esac
done
case "$url" in
*'/releases?per_page=100&page=1') cat "$FIXTURE_RELEASES" ;;
*'/releases/download/'*) cp "$FIXTURE_DIR/${url##*/}" "$out" ;;
*) exit 1 ;;
esac
EOF
chmod +x "$tmp/mock/"*
export PATH="$tmp/mock:$PATH"
export FIXTURE_DIR="$tmp/release"
export FIXTURE_RELEASES="$tmp/releases.json"
export ASDF_INSTALL_TYPE=version ASDF_INSTALL_VERSION=1.2.3
export ASDF_DOWNLOAD_PATH="$tmp/download" ASDF_INSTALL_PATH="$tmp/install"

cat >"$FIXTURE_RELEASES" <<'EOF'
[
  {"tag_name":"v1.10.0","draft":false,"prerelease":false,"assets":[{"name":"blood-1.10.0-linux-x86_64.tar.gz"},{"name":"SHA256SUMS.txt"}]},
  {"tag_name":"v1.2.3","draft":false,"prerelease":false,"assets":[{"name":"blood-1.2.3-linux-x86_64.tar.gz"},{"name":"SHA256SUMS.txt"}]},
  {"tag_name":"v2.0.0","draft":false,"prerelease":true,"assets":[{"name":"blood-2.0.0-linux-x86_64.tar.gz"},{"name":"SHA256SUMS.txt"}]},
  {"tag_name":"v3.0.0","draft":false,"prerelease":false,"assets":[{"name":"SHA256SUMS.txt"}]}
]
EOF
[ "$("$plugin_dir/bin/list-all")" = "1.2.3 1.10.0" ]

mkdir "$ASDF_DOWNLOAD_PATH"
"$plugin_dir/bin/download"
"$plugin_dir/bin/install"
[ "$("$ASDF_INSTALL_PATH/bin/blood" --version)" = "blood 1.2.3" ]
[ -s "$ASDF_INSTALL_PATH/bin/std-store/sysroot.k2" ]

rm -rf "$ASDF_DOWNLOAD_PATH"
printf 'bad checksum\n' >"$FIXTURE_DIR/SHA256SUMS.txt"
if "$plugin_dir/bin/download" >/dev/null 2>&1; then
	printf '%s\n' "Expected checksum failure." >&2
	exit 1
fi
[ ! -e "$ASDF_DOWNLOAD_PATH" ]

printf '%064d  %s\n' 0 "blood-1.2.3-linux-x86_64.tar.gz" >"$FIXTURE_DIR/SHA256SUMS.txt"
if "$plugin_dir/bin/download" >/dev/null 2>&1; then
	printf '%s\n' "Expected checksum mismatch." >&2
	exit 1
fi
[ ! -e "$ASDF_DOWNLOAD_PATH" ]

ln -s /tmp "$tmp/content/unsafe"
tar -czf "$tmp/release/blood-1.2.3-linux-x86_64.tar.gz" -C "$tmp/content" .
shasum -a 256 "$tmp/release/blood-1.2.3-linux-x86_64.tar.gz" | awk '{print $1 "  blood-1.2.3-linux-x86_64.tar.gz"}' >"$tmp/release/SHA256SUMS.txt"
if "$plugin_dir/bin/download" >/dev/null 2>&1; then
	printf '%s\n' "Expected unsafe archive failure." >&2
	exit 1
fi
[ ! -e "$ASDF_DOWNLOAD_PATH" ]

rm "$tmp/content/unsafe"
printf '#!/usr/bin/env bash\nprintf "blood 9.9.9\\n"\n' >"$tmp/content/blood"
tar -czf "$tmp/release/blood-1.2.3-linux-x86_64.tar.gz" -C "$tmp/content" .
shasum -a 256 "$tmp/release/blood-1.2.3-linux-x86_64.tar.gz" | awk '{print $1 "  blood-1.2.3-linux-x86_64.tar.gz"}' >"$tmp/release/SHA256SUMS.txt"
if "$plugin_dir/bin/download" >/dev/null 2>&1; then
	printf '%s\n' "Expected executable version mismatch." >&2
	exit 1
fi
[ ! -e "$ASDF_DOWNLOAD_PATH" ]

if ASDF_INSTALL_TYPE=ref "$plugin_dir/bin/download" >/dev/null 2>&1; then
	printf '%s\n' "Expected ref rejection." >&2
	exit 1
fi
if ASDF_INSTALL_VERSION=1.2.3/../../bad "$plugin_dir/bin/download" >/dev/null 2>&1; then
	printf '%s\n' "Expected version rejection." >&2
	exit 1
fi
printf '%s\n' "Plugin checks passed."
