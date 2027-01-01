#!/bin/sh
# shellcheck shell=dash
# Install, update or remove luci-theme-outline on an OpenWrt router.
#
#   wget -qO- https://raw.githubusercontent.com/Kook-9527/luci-theme-outline/master/install.sh | sh
#
# Options (after `sh -s --` when piped):
#   --version vX.Y.Z   install that release instead of the latest
#   --no-activate      install without switching LuCI to Outline
#   --check            download and verify only; do not install or change settings
#   --uninstall        remove the theme; its settings stay in /etc/config/outline
#   --purge            remove the theme, its settings and uploaded brand images
#
# Run on the router as root. Works with opkg (OpenWrt ≤ 24.10) and apk
# (25.12+). Later updates can also be installed from LuCI:
# System › System › Language and Style (its Outline section).

set -e

REPO="${OUTLINE_REPO:-Kook-9527/luci-theme-outline}"
PKG=luci-theme-outline
MEDIA=/luci-static/outline
DEPS="luci-base rpcd-mod-ucode ucode-mod-fs ucode-mod-uci uclient-fetch jsonfilter"

VERSION=
ACTIVATE=1
ACTION=install
CHECK_ONLY=0

while [ $# -gt 0 ]; do
	case "$1" in
		--version) [ $# -ge 2 ] && [ -n "$2" ] || { echo "install.sh: --version requires a value" >&2; exit 2; }; VERSION="$2"; shift 2 ;;
		--version=*) VERSION="${1#*=}"; shift ;;
		--no-activate) ACTIVATE=0; shift ;;
		--check) CHECK_ONLY=1; shift ;;
		--uninstall) ACTION=uninstall; shift ;;
		--purge) ACTION=purge; shift ;;
		-h|--help) echo "usage: install.sh [--version vX.Y.Z] [--no-activate] [--check | --uninstall | --purge]"; exit 0 ;;
		*) echo "install.sh: unknown option $1" >&2; exit 2 ;;
	esac
done

say() { printf '\033[1m›\033[0m %s\n' "$*"; }
die() { printf '\033[31merror:\033[0m %s\n' "$*" >&2; exit 1; }

printf '%s' "$REPO" | grep -Eq '^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$' || die "invalid repository"
[ "$CHECK_ONLY" = 0 ] || [ "$ACTION" = install ] || die "--check cannot remove the theme"
[ "$(id -u)" = 0 ] || die "run this as root on the router"
[ -f /etc/openwrt_release ] || die "this does not look like OpenWrt"

if [ -x /usr/bin/apk ]; then PM=apk
elif [ -x /bin/opkg ]; then PM=opkg
else die "neither opkg nor apk was found"
fi

TMP="$(mktemp -d /tmp/outline-install.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT INT TERM

fetch() { # url file [accept]
	# Clear incomplete/stale output; a failed transfer must never count as success.
	local url="$1" dst="$2" accept="${3:-}"
	rm -f "$dst"
	if command -v curl >/dev/null 2>&1 && {
		if [ -n "$accept" ]; then curl -fsSL --connect-timeout 10 --max-time 60 -H "Accept: $accept" -o "$dst" "$url"
		else curl -fsSL --connect-timeout 10 --max-time 60 -o "$dst" "$url"; fi
	} && [ -s "$dst" ]; then return 0; fi
	rm -f "$dst"
	if command -v uclient-fetch >/dev/null 2>&1 && {
		if [ -n "$accept" ]; then uclient-fetch -q -T 30 --header="Accept: $accept" -O "$dst" "$url"
		else uclient-fetch -q -T 30 -O "$dst" "$url"; fi
	} && [ -s "$dst" ]; then return 0; fi
	rm -f "$dst"
	if command -v wget >/dev/null 2>&1 && {
		if [ -n "$accept" ]; then wget -q -T 30 --header="Accept: $accept" -O "$dst" "$url"
		else wget -q -T 30 -O "$dst" "$url"; fi
	} && [ -s "$dst" ]; then return 0; fi
	rm -f "$dst"
	return 1
}

json() { # file expression -- jsonfilter is in every OpenWrt base image
	jsonfilter -i "$1" -e "$2" 2>/dev/null
}

installed() {
	case "$PM" in
		apk) apk info -e "$1" >/dev/null 2>&1 ;;
		*)   [ -f "/usr/lib/opkg/info/$1.control" ] ;;
	esac
}

clear_luci_cache() {
	rm -f /tmp/luci-indexcache* 2>/dev/null || true
	rm -rf /tmp/luci-modulecache 2>/dev/null || true
}

# ── Remove ──

deactivate() {
	local fallback="" name path
	if [ -d /www/luci-static/bootstrap ]; then
		fallback=/luci-static/bootstrap
	else
		for name in $(uci -q show luci.themes | sed -n 's/^luci\.themes\.\([^=]*\)=.*/\1/p'); do
			path="$(uci -q get "luci.themes.$name")"
			[ "$path" != "$MEDIA" ] && [ -d "/www$path" ] && { fallback="$path"; break; }
		done
	fi
	if [ "$(uci -q get luci.main.mediaurlbase || true)" = "$MEDIA" ]; then
		[ -n "$fallback" ] || die "no usable fallback LuCI theme; install Bootstrap before removal"
		uci -q set luci.main.mediaurlbase="$fallback"
	fi
	uci -q delete luci.themes.Outline || true
	uci -q commit luci
}

remove() {
	say "Switching LuCI away from Outline"
	deactivate
	[ ! -x /usr/libexec/outline/root-page ] || /usr/libexec/outline/root-page
	if installed "$PKG"; then
		say "Removing $PKG"
		case "$PM" in
			apk) apk del "$PKG" ;;
			*)   opkg remove "$PKG" ;;
		esac
	fi
	rm -rf /www/luci-static/outline /usr/share/ucode/luci/template/themes/outline \
		/www/luci-static/resources/outline /www/luci-static/resources/view/outline /usr/libexec/outline
	rm -f /www/luci-static/resources/menu-outline.js /www/luci-static/resources/sidebar-outline.js \
		/www/luci-static/resources/router-outline.js \
		/usr/share/rpcd/ucode/luci.outline /usr/share/rpcd/acl.d/luci-theme-outline.json \
		/usr/share/luci/menu.d/luci-theme-outline.json \
		/usr/lib/lua/luci/i18n/outline.zh-cn.lmo /www/outline.html
	if [ "$ACTION" = purge ]; then
		say "Deleting settings and brand images"
		rm -rf /www/luci-static/outline-brand /etc/outline
		rm -f /etc/config/outline
	fi
	clear_luci_cache
	/etc/init.d/rpcd reload >/dev/null 2>&1 || true
	say "Done. LuCI uses $(uci -q get luci.main.mediaurlbase) now."
}

if [ "$ACTION" != install ]; then
	remove
	exit 0
fi

# ── Resolve the release ──
#
# GitHub's API rate-limits shared and CGNAT addresses, so it is not the first
# choice: the release's manifest.json (CDN-served, with checksums), then the
# API, then the public Atom feed plus the release's asset list. The theme's
# Package page uses the same chain (/usr/libexec/outline/job).

TAG='' URLS='' SHA_FILE=''
if [ -n "$VERSION" ]; then
	TAG="$VERSION"
	case "$TAG" in v*) ;; *) TAG="v$TAG" ;; esac
	printf '%s' "$TAG" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$' || die "invalid version"
	if fetch "https://github.com/$REPO/releases/download/$TAG/manifest.json" "$TMP/manifest.json"; then
		URLS="$(json "$TMP/manifest.json" '@.files[*].url' || true)"; SHA_FILE="$TMP/manifest.json"
	fi
else
	say "Looking up the latest release of github.com/$REPO"
	if fetch "https://github.com/$REPO/releases/latest/download/manifest.json" "$TMP/manifest.json" &&
	   TAG="$(json "$TMP/manifest.json" '@.tag')" && [ -n "$TAG" ]; then
		URLS="$(json "$TMP/manifest.json" '@.files[*].url')"; SHA_FILE="$TMP/manifest.json"
	elif fetch "https://api.github.com/repos/$REPO/releases/latest" "$TMP/api.json" &&
	     TAG="$(json "$TMP/api.json" '@.tag_name')" && [ -n "$TAG" ]; then
		URLS="$(json "$TMP/api.json" '@.assets[*].browser_download_url')"
	elif fetch "https://github.com/$REPO/releases.atom" "$TMP/releases.atom"; then
		TAG="$(grep -o 'releases/tag/[^"<]*' "$TMP/releases.atom" | head -n1 | sed 's#releases/tag/##')"
	fi
	[ -n "$TAG" ] || die "no release found -- check the router's internet connection"
fi
printf '%s' "$TAG" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$' || die "invalid release tag"
if [ -z "$URLS" ]; then
	fetch "https://github.com/$REPO/releases/expanded_assets/$TAG" "$TMP/assets.html" ||
		die "release $TAG not found"
	URLS="$(grep -o "/$REPO/releases/download/$TAG/[^\"]*" "$TMP/assets.html" | sed 's#^#https://github.com#' | sort -u)"
fi

case "$PM" in
	apk) URL="$(echo "$URLS" | grep "/$PKG-[0-9][^/]*\.apk\$" | head -n1)" ;;
	*)   URL="$(echo "$URLS" | grep "/${PKG}_[^/]*_all\.ipk\$" | head -n1)" ;;
esac
[ -n "$URL" ] || die "release $TAG has no .$([ "$PM" = apk ] && echo apk || echo ipk) package"
NAME="${URL##*/}"
case "$NAME" in ""|*[!A-Za-z0-9._-]*) die "invalid package filename" ;; esac
[ "$URL" = "https://github.com/$REPO/releases/download/$TAG/$NAME" ] ||
	die "unexpected release package URL"
FILE="$TMP/$NAME"

# The package's URL in GitHub's API, tried first: github.com sends every
# answer, its redirects to release files too, with a Content-Security-Policy
# header that can outgrow uclient-fetch's 4 KB line buffer, and it stalls
# there; the API's headers are short. Best effort: github.com stays the
# fallback. The API also carries GitHub's own sha256 of the file.
[ "$(json "$TMP/api.json" '@.tag_name' || true)" = "$TAG" ] ||
	fetch "https://api.github.com/repos/$REPO/releases/tags/$TAG" "$TMP/api.json" || true
API_URL="$(json "$TMP/api.json" "@.assets[@.name='${URL##*/}'].url" || true)"
case "$API_URL" in "https://api.github.com/repos/$REPO/releases/assets/"*) ;; *) API_URL='' ;; esac
case "${API_URL##*/}" in ""|*[!0-9]*) API_URL='' ;; esac
API_SHA="$(json "$TMP/api.json" "@.assets[@.name='${URL##*/}'].digest" | sed -n 's/^sha256:\([0-9a-f]\{64\}\)$/\1/p')"

# ── Verify, then install ──

want=''
[ -z "$SHA_FILE" ] || want="$(json "$SHA_FILE" "@.files[@.name='$NAME'].sha256" || true)"
[ -n "$want" ] || want="$API_SHA"
if [ -z "$want" ] && fetch "https://github.com/$REPO/releases/download/$TAG/sha256sums.txt" "$TMP/sha256sums.txt"; then
	want="$(awk -v name="$NAME" '$2==name || $2=="*"name {print $1; exit}' "$TMP/sha256sums.txt")"
fi
printf '%s' "$want" | grep -Eq '^[0-9a-f]{64}$' || die "no valid SHA-256 for $NAME; nothing was installed"
verify_file() { [ -s "$FILE" ] && [ "$(sha256sum "$FILE" | cut -d' ' -f1)" = "$want" ]; }

say "Downloading $NAME ($TAG)"
if [ -z "$API_URL" ] || ! fetch "$API_URL" "$FILE" application/octet-stream || ! verify_file; then
	fetch "$URL" "$FILE" || die "download failed: $URL"
fi
verify_file || die "checksum mismatch -- nothing was installed"
say "Checksum verified"
if [ "$CHECK_ONLY" = 1 ]; then
	say "Check complete ($PM, $TAG); no packages or settings changed."
	exit 0
fi

missing=
for d in $DEPS; do installed "$d" || missing="$missing $d"; done
if [ -n "$missing" ]; then
	say "Refreshing package lists for:$missing"
	case "$PM" in
		apk) apk update >/dev/null ;;
		*)   opkg update >/dev/null ;;
	esac
fi

previous_theme="$(uci -q get luci.main.mediaurlbase || true)"
say "Installing with $PM"
case "$PM" in
	apk) apk add --allow-untrusted "$FILE" ;;
	*)   opkg install --force-reinstall "$FILE" ;;
esac

if [ "$ACTIVATE" = 1 ]; then
	uci -q batch <<-EOF
		set luci.themes.Outline=$MEDIA
		set luci.main.mediaurlbase=$MEDIA
		commit luci
	EOF
elif [ -n "$previous_theme" ] && [ -d "/www$previous_theme" ]; then
	uci -q set luci.main.mediaurlbase="$previous_theme"
	uci -q commit luci
fi
[ ! -x /usr/libexec/outline/root-page ] || /usr/libexec/outline/root-page
clear_luci_cache
/etc/init.d/rpcd reload >/dev/null 2>&1 || true

ADDR="$(uci -q get network.lan.ipaddr 2>/dev/null | cut -d/ -f1 || true)"
say "Outline $TAG is installed$([ "$ACTIVATE" = 1 ] && echo " and active")."
say "Open http://${ADDR:-<router>}/cgi-bin/luci -- settings: System › System › Language and Style."
