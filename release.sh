#!/bin/bash
# Open Mapple Crystal for the realme 8i (spaced): iPadOS 18.7.10 (22H374), put together on your computer from this
# release's files, the iPad's IPSW and parts of the iPhone XS's (read by range from Apple). Nothing of Apple's or the
# phone maker's is in the release: the iOS parts are made by mapple-assemble, for you only, and the zips read the
# phone's firmware on the phone. Dual boot only: Android stays.
#
#   ./release.sh [-ipsw IPAD.ipsw] [-ipsw-xs XS.ipsw]   runs mapple-assemble-macos on this release (Windows and Linux:
#	run the assets' mapple-assemble for them with -release DIR); see mapple-assemble's usage
#   The release's files go in assets/ first: gh release download <tag> -D assets (or by hand from the release page).
#
#   Maintainers:
#   ./release.sh pack OUT TOP TAG [--rehearsal]   assets/, assets/SHA256SUMS and MANIFEST for TAG
#	(crystal-VERSION-ipadosMAJOR.MINOR_DEVICE: crystal-1.0-ipados18.7_spaced) from an mka build of mapple_spaced_split (OUT, its product directory) of the tree TOP,
#	every project clean and at origin/main or its ipados-18.7-xnu11215 branch (--rehearsal: any commit, the tag marked
#	as such). The iPad IPSW: ROOT_IPSW, else mka's copy in TOP/out/dl; the iPhone XS's is read by range from Apple, or
#	from ROOT_IPSW_XS. The images the installer writes (root, ranges, payload) are made once here, as on a phone, for
#	their hashes, a root for each size of xnusys in turn: about 16 GB in a temporary folder (TMPDIR). LICENCES names
#	the licence list NOTICE is made from.
#	MAPPLE_INSTALL names the mapple_install checkout (at an annotated tag) the executor's script comes from, and
#	MAPPLE_INSTALL_BIN the executor built from it, whose SHA-256 the tag's message names.
#   ./release.sh sign KEY   MANIFEST.sig with the release key (ssh-keygen asks for its passphrase)
set -euo pipefail
cd "$(dirname "$0")"
H=$PWD A=$H/assets
line=ipados-18.7-xnu11215 name=Crystal

conf() { sed -n "s/^	\{0,1\}$1	//p" "$2" | head -1; }
sha() { shasum -a 256 "$1" | cut -d' ' -f1; }

# not mapple/splitboot: its split.c is in the executor only, and mapple_install's tag names the commit it was built from
projects="build/mapple vendor/mapple device/realme/spaced mapple/loader mapple/userland mapple/gpu/mali
	kernel/mapple kernel/mediatek/common kernel/mediatek/mt6781"

pack() {
	local out=$1 top=$2 tag=$3 rehearsal=${4:-} f r k d ipsw t bins pin cc dc mf mi mt ver tos os dv
	for r in mapple/manager mapple/telephony hardware/mediatek/telephony; do
		[ ! -d "$top/$r" ] || projects="$projects $r"
	done
	projects="$projects mapple/assembler"
	r=$(echo "$name" | tr '[:upper:]' '[:lower:]')
	[[ $tag =~ ^$r-([0-9]+(\.[0-9]+)*)-ipados([0-9]+\.[0-9]+)_([a-z0-9]+)$ ]] ||
		{ echo "pack: TAG is $r-VERSION-ipadosMAJOR.MINOR_DEVICE, e.g. $r-1.0-ipados18.7_spaced" >&2; exit 1; }
	ver=${BASH_REMATCH[1]} tos=${BASH_REMATCH[3]} dv=${BASH_REMATCH[4]}
	[ -z "$rehearsal" ] || tag=$tag-rehearsal
	for r in $projects; do
		[ -z "$(git -C "$top/$r" status --porcelain --untracked-files=no)" ] || { echo "pack: $r has changes" >&2; exit 1; }
		[ -n "$rehearsal" ] || git -C "$top/$r" for-each-ref --format='%(objectname)' refs/remotes/origin/main \
			"refs/remotes/*/$line" | grep -qx "$(git -C "$top/$r" rev-parse HEAD)" ||
			{ echo "pack: $r is not at origin/main or its $line branch" >&2; exit 1; }
	done
	cc=$top/vendor/mapple/config/common.conf dc=$top/device/realme/spaced/device.conf
	mf=$top/build/mapple/root-manifest/spaced.txt
	[ "$dv" = "$(sed -n 's/^device //p' "$dc")" ] || { echo "pack: TAG's device is not device.conf's" >&2; exit 1; }
	# a fresh install makes a 27 GiB xnusys; an update writes the root in place, so the 22 GiB one of earlier releases
	# gets a root of its own (root_size_22). Both leave 2 GiB after the root, for the saved area, the logs and the record
	[ "$(conf split_size "$dc")" = 27 ] || { echo "pack: split_size must be 27 (a fresh install's xnusys)" >&2; exit 1; }
	[ "$(conf root_size "$dc")" = 25g ] && [ "$(conf root_size_22 "$dc")" = 20g ] ||
		{ echo "pack: root_size must be 25g and root_size_22 20g: 2 GiB under their xnusys" >&2; exit 1; }
	for f in "$out/split/mtkloader.bin" "$out/split/cmdline" "$out/split/xnup.bin" "$mf" \
		"$top/build/mapple/tools/clockpatch/clock13m.tsv"; do
		[ -f "$f" ] || { echo "pack: no $f: lunch mapple_spaced_split-user; mka" >&2; exit 1; }
	done
	k=$(python3 - "$out/split/xnup.bin" <<'EOF2'
import struct, sys
d, p = open(sys.argv[1], 'rb').read(), 8
while d[p:p + 16].strip(b'\0'):
    name, size = struct.unpack_from('<16sI', d, p)
    if name.rstrip(b'\0') == b'kernel.ver':
        print(d[p + 24:p + 24 + size].rstrip(b'\0').decode())
    p += 24 + (size + 15) // 16 * 16
EOF2
)
	[ "$k" = "mapple-$(conf soc "$dc")-g$(git -C "$top/kernel/mediatek/common" rev-parse --short=8 HEAD)" ] ||
		{ echo "pack: the kernel in $out ($k) is not common's HEAD: mka again" >&2; exit 1; }
	rm -rf "$A"; mkdir -p "$A"
	# the archives name root:wheel as every file's owner, not this Mac's user (the assembler makes them root's anyway)
	# and carry nothing else of this Mac's: plain ustar, no xattrs (provenance, quarantine), ACLs or flags
	own="--uid 0 --gid 0 --uname root --gname wheel --format ustar --no-xattrs --no-acls --no-fflags --no-mac-metadata"
	cp "$out/shim.Image" "$A/"
	# the on-phone executor and its script from mapple_install at an annotated tag; the executor is built apart (static
	# aarch64, the release key compiled in), given as MAPPLE_INSTALL_BIN and taken only if its SHA-256 is the one the
	# tag's message names ("mapple-install <sha256>")
	mi=${MAPPLE_INSTALL:?pack: MAPPLE_INSTALL=<the mapple_install checkout> ./release.sh pack ...}
	[ -z "$(git -C "$mi" status --porcelain --untracked-files=no)" ] || { echo "pack: $mi has changes" >&2; exit 1; }
	mt=$(git -C "$mi" describe --exact-match HEAD 2>/dev/null) || { echo "pack: $mi is not at an annotated tag" >&2; exit 1; }
	f=$(git -C "$mi" tag -l --format='%(contents)' "$mt" | sed -n 's/^mapple-install \([0-9a-f]\{64\}\)$/\1/p')
	[ -n "$f" ] && [ "$(sha "${MAPPLE_INSTALL_BIN:?pack: MAPPLE_INSTALL_BIN=<the executor built from $mt>}")" = "$f" ] ||
		{ echo "pack: $MAPPLE_INSTALL_BIN is not the mapple-install tag $mt names" >&2; exit 1; }
	cp "$MAPPLE_INSTALL_BIN" "$A/mapple-install"
	cp "$mi/src/update-binary-recover" "$A/"
	cp "$out/split/mtkloader.bin" "$A/mtkloader-split.bin"
	# mka stages Apple's files (the iPhone XS's, the iPad's moved ones) beside ours: the overlay takes only the root
	# manifest's files of ours (f, k, l) and their directories, and anything the manifest does not name stops the pack
	d=$(mktemp -d)
	python3 - "$out/root" "$mf" > "$d/overlay.lst" <<'EOF2'
import os, sys
root, kinds = sys.argv[1], {}
for line in open(sys.argv[2]):
    f = line.rstrip('\n').split('\t')
    if len(f) == 7:
        kinds[f[5]] = f[0]
keep, bad = set(), []
for dp, dn, fn in os.walk(root):
    for n in fn + [x for x in dn if os.path.islink(os.path.join(dp, x))]:
        p = os.path.join(dp, n)[len(root):]
        k = kinds.get(p)
        if k in ('f', 'k', 'l'):
            keep.add('.' + p)
            q = os.path.dirname(p)
            while q != '/':
                keep.add('.' + q)
                q = os.path.dirname(q)
        elif k not in ('a', 'p', 'e'):
            bad.append(p)
if bad:
    sys.exit('pack: not in the root manifest: ' + ' '.join(sorted(bad)))
print('\n'.join(sorted(keep)))
EOF2
	tar -C "$out/root" $own -n -T "$d/overlay.lst" -cf "$A/root-overlay.tar"
	# the Mapple app alone, for builds without the private mapple_manager (common.conf's mapple_app pin)
	tar -C "$out/root" $own -cf "$A/mapple-app.tar" ./Applications/Mapple.app ./usr/lib/mapple
	f="$tag" && f=${f%-rehearsal}
	pin="mapple_app_url	https://github.com/open-mapple/mapple_releases/releases/download/$f/mapple-app.tar
mapple_app_size	$(stat -f %z "$A/mapple-app.tar")
mapple_app_sha256	$(sha "$A/mapple-app.tar")"
	if [ "$(grep '^mapple_app_' "$cc")" != "$pin" ]; then
		echo "pack: vendor/mapple/config/common.conf must pin this release's Mapple app; land these lines, then pack again:" >&2
		echo "$pin" >&2
		[ -n "$rehearsal" ] || exit 1
	fi
	# Mapple's Home shows the release from /usr/share/mapple/release (one line after the device name): the line's
	# name and the version, not the tag
	f=$(mktemp -d)
	mkdir -p "$f/usr/share/mapple"
	t=${tag%-rehearsal}
	echo "$name $ver${tag#"$t"}" > "$f/usr/share/mapple/release"
	chmod 644 "$f/usr/share/mapple/release"
	touch -t 202601010000 "$f/usr/share/mapple/release"	# the same archive from the same build
	tar -C "$f" $own -rf "$A/root-overlay.tar" ./usr/share/mapple/release
	rm -rf "$f"
	# what the assembler reads: the device's settings, the zips' update-binary, the root manifest it checks the root
	# against and the shared cache's clock patch table. The manifest is the daily's (userdebug) less what only a
	# userdebug build installs (mka's step_userland: mappled and /private/var/root/mapple-dev)
	mkdir -p "$d/m/build/mapple/root-manifest"
	awk -F'\t' '!(NF == 7 && ($6 == "/usr/libexec/mappled" || index($6, "/private/var/root/mapple-dev/") == 1))' "$mf" \
		> "$d/m/build/mapple/root-manifest/spaced.txt"
	tar $own -cf "$A/tools.tar" -C "$top" build/mapple/LICENSE build/mapple/NOTICE build/mapple/installer/update-binary \
		-C "$d/m" build/mapple/root-manifest/spaced.txt \
		-C "$top" build/mapple/tools/clockpatch/clock13m.tsv device/realme/spaced/device.conf
	# the ADT and the payload with /product's Apple properties left out (the assembler puts the IPSW's back in)
	f=$top/out/dl/dt/$(conf dt_member "$cc")
	[ -f "$f" ] && [ "$(sha "$f")" = "$(conf dt_sha256 "$cc")" ] || { echo "pack: no $f, or not its pin: mka headers" >&2; exit 1; }
	python3 "$top/build/mapple/tools/extract-dt.py" "$f" "$d/d321ap.adt" >/dev/null
	t=
	[ "$(conf resize "$dc")" != 1 ] || t=--resize
	# shellcheck disable=SC2046
	PRODUCT_ADT=$d/d321ap.adt python3 "$top/build/mapple/tools/mkadt.py" "$d/full.adt" $(conf adt "$dc") $t >/dev/null
	python3 - "$top/build/mapple/tools" "$d/d321ap.adt" "$d/full.adt" "$A/adt.template" <<'EOF2'
import sys
sys.path.insert(0, sys.argv[1])
import adt
xs, _ = adt.parse(open(sys.argv[2], 'rb').read())
apple = {k: v for k, f, v in next(c for c in xs.children if c.name == 'product').props
         if not f and k not in ('name', 'AAPL,phandle')}
root, _ = adt.parse(open(sys.argv[3], 'rb').read())
product = next(c for c in root.children if c.name == 'product')
kept = [(k, f, v) for k, f, v in product.props if k in ('name', 'AAPL,phandle') or apple.get(k) != v]
kept += [(k, True, b'') for k in apple if k not in {k for k, _, _ in product.props}]  # what mkadt.py leaves out stays out
assert all(k in apple for k, _, _ in kept if k not in ('name', 'AAPL,phandle')), 'a /product property not from the IPSW'
product.props = kept
open(sys.argv[4], 'wb').write(adt.serialize(root))
EOF2
	python3 "$top/build/mapple/tools/mkpayload.py" "$out/kernel" "$A/adt.template" "$A/xnu-split.template" \
		--cmdline "$(cat "$out/split/cmdline")" >/dev/null
	ipsw=${ROOT_IPSW:-$top/out/dl/root_ipsw-$(basename "$(conf root_ipsw_url "$cc")")}
	[ -f "$ipsw" ] && [ "$(stat -f %z "$ipsw")" = "$(conf root_ipsw_size "$cc")" ] || { echo "pack: no $ipsw, or not its size" >&2; exit 1; }
	# the OS the release ranks by: the IPSW's version and build; TAG names its major.minor
	os=iPadOS\ $(python3 -c 'import plistlib, sys, zipfile
m = plistlib.loads(zipfile.ZipFile(sys.argv[1]).read("BuildManifest.plist"))
print(m["ProductVersion"], "(%s)" % m["ProductBuildVersion"])' "$ipsw")
	[[ $os =~ ^iPadOS\ ([0-9]+\.[0-9]+)(\.[0-9]+)*\ \([A-Za-z0-9]+\)$ ]] && [ "$tos" = "${BASH_REMATCH[1]}" ] ||
		{ echo "pack: TAG does not name the IPSW's $os" >&2; exit 1; }
	# The iPad's OS and cryptexes by hash; the iPhone XS's device tree by its pin, and its OS image by size only: the
	# assembler reads that one by range, its AEA segments authenticated and every file taken checked by the root manifest
	python3 - "$ipsw" "$top/build/mapple/tools" "$(conf dt_ipsw_url "$cc")" "$(conf dt_member "$cc")" "$(conf dt_sha256 "$cc")" \
		"$(stat -f %z "$f")" "$(conf kblayouts_os_member "$cc")" > "$d/members" <<'EOF2'
import hashlib, plistlib, sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
m = plistlib.loads(z.read('BuildManifest.plist'))['BuildIdentities'][0]['Manifest']
for role, name in (('os', m['OS']['Info']['Path']), ('systemos', m['Cryptex1,SystemOS']['Info']['Path']),
                   ('appos', m['Cryptex1,AppOS']['Info']['Path'])):
    h, n = hashlib.sha256(), 0
    with z.open(name) as r:
        for b in iter(lambda: r.read(1 << 20), b''):
            h.update(b)
            n += len(b)
    print('ipsw_member', role, h.hexdigest(), n, name)
sys.path.insert(0, sys.argv[2])
import remotezip
print('ipsw_member devicetree', sys.argv[5], sys.argv[6], sys.argv[4])
size = next(u for n, _, _, u, _, _ in remotezip.central_dir(sys.argv[3]) if n == sys.argv[7])
print('ipsw_member xs-os -', size, sys.argv[7])
EOF2
	# mapple-assemble for Windows, Linux (Termux too) and macOS: reproducible, the same commit and Go give the same bytes
	bins="mapple-assemble-windows-amd64.exe mapple-assemble-linux-amd64 mapple-assemble-linux-arm64 mapple-assemble-macos"
	for t in windows/amd64/mapple-assemble-windows-amd64.exe linux/amd64/mapple-assemble-linux-amd64 \
		linux/arm64/mapple-assemble-linux-arm64 darwin/amd64/mac-amd64 darwin/arm64/mac-arm64; do
		(cd "$top/mapple/assembler" && GOTOOLCHAIN=go1.27.4 CGO_ENABLED=0 GOOS=${t%%/*} GOARCH=$(echo "$t" | cut -d/ -f2) \
			go build -trimpath -buildvcs=false -ldflags='-s -w -buildid=' -o "$d/${t##*/}" ./cmd/mapple-assemble) ||
			{ echo "pack: building mapple-assemble failed" >&2; exit 1; }
	done
	lipo -create -output "$A/mapple-assemble-macos" "$d/mac-amd64" "$d/mac-arm64"
	codesign -s - -f "$A/mapple-assemble-macos" 2>/dev/null
	for f in mapple-assemble-windows-amd64.exe mapple-assemble-linux-amd64 mapple-assemble-linux-arm64; do mv "$d/$f" "$A/"; done
	uninstall_zip "$A/mapple-$tag-uninstall.zip" "$top" "$A/mapple-install"
	notice
	nohome "$A"/*
	{
		echo "release $tag"
		echo "device $dv"
		echo "name Crystal"
		echo "version $ver"
		echo "line $line"
		echo "os $os"
		echo "ipsw $(conf root_ipsw_size "$cc") $(conf root_ipsw_sha256 "$cc")"
		echo "ipsw_url $(conf root_ipsw_url "$cc")"
		echo "ipsw_name iPadOS 18.7.10 (22H374) for the 10.2-inch iPad"
		echo "ipsw_xs_url $(conf dt_ipsw_url "$cc")"
		echo "ipsw_xs_name iOS 18.7.10 (22H374) for the iPhone XS"
		echo "boot split"
		echo "split_cmdline $(cat "$out/split/cmdline")"
		echo "split_size $(conf split_size "$dc")"
		for f in adt payload_max root_size root_size_22; do echo "$f $(conf $f "$dc")"; done
		echo "kver $k"
		for r in $projects; do
			echo "source $r $(git -C "$top/$r" rev-parse HEAD)"
		done
		echo "source mapple_install $(git -C "$mi" rev-parse HEAD) $mt"
		cat "$d/members"
		for f in shim.Image mtkloader-split.bin mapple-install root-overlay.tar mapple-app.tar tools.tar adt.template \
			xnu-split.template NOTICE update-binary-recover "mapple-$tag-uninstall.zip" $bins; do
			echo "file $(sha "$A/$f") $(stat -f %z "$A/$f") $f"
		done
	} > "$H/MANIFEST"
	rm -rf "$d"
	rm -f "$H/MANIFEST.sig"
	images "$ipsw"
	sed -n 's/^file \([0-9a-f]*\) [0-9]* \(.*\)/\1  \2/p' "$H/MANIFEST" > "$A/SHA256SUMS"
	cat "$H/MANIFEST"
	echo "Next: ./release.sh sign <the release key>; commit MANIFEST, MANIFEST.sig and notes/$tag.md; tag $tag;"
	echo "gh release create $tag assets/* MANIFEST MANIFEST.sig allowed_signers --notes-file notes/$tag.md"
}

# uninstall_zip OUT TOP MAPPLE_INSTALL: the uninstall zip for phones installed by Mapple Installer alone, the same bytes
# as mapple-assemble's: its own zip writer and Go, and its members as assemble.go lists them
uninstall_zip() {
	local w r=0
	grep -qF '{uninstall, []release.Member{inst, {Name: "uninstall", Mode: 0o644, Data: []byte("split-uninstall\n")}}},' \
		"$2/mapple/assembler/cmd/mapple-assemble/assemble.go" ||
		{ echo "pack: mapple-assemble makes another uninstall zip now: change uninstall_zip with it" >&2; exit 1; }
	w=$(mktemp -d)
	cat > "$w/main.go" <<'EOF2'
package main

import (
	"log"
	"os"

	"github.com/open-mapple/mapple_assembler/internal/release"
)

func read(path string) []byte {
	b, err := os.ReadFile(path)
	if err != nil {
		log.Fatal(err)
	}
	return b
}

func main() {
	if err := release.Zip(os.Args[1], read(os.Args[2]), []release.Member{
		{Name: "mapple-install", Mode: 0o755, Data: read(os.Args[3])},
		{Name: "uninstall", Mode: 0o644, Data: []byte("split-uninstall\n")},
	}); err != nil {
		log.Fatal(err)
	}
}
EOF2
	(cd "$2/mapple/assembler" && echo "{\"Replace\": {\"$PWD/cmd/uninstall-zip/main.go\": \"$w/main.go\"}}" > "$w/overlay.json" &&
		GOTOOLCHAIN=go1.27.4 go run -overlay "$w/overlay.json" ./cmd/uninstall-zip "$1" "$2/build/mapple/installer/update-binary" "$3") || r=1
	rm -rf "${w:?}"
	[ $r = 0 ] || { echo "pack: making the uninstall zip failed" >&2; exit 1; }
}

# no file of the release may carry this Mac's home path (tars are plain, so their files are read too)
nohome() {
	local f
	f=$(LC_ALL=C grep -l -a -F -e "$HOME" -- "$@") || [ $? = 1 ] || { echo "pack: could not read the assets" >&2; exit 1; }
	[ -z "$f" ] || { echo "pack: the home path is in: $f" >&2; exit 1; }
}

# assets/NOTICE, the release's licences and credits: the licence list (LICENCES, reference/licences.md) rendered as
# text, then the texts of mapple-assemble's libraries as it prints them
notice() {
	python3 - "${LICENCES:?pack: LICENCES=<the licence list> ./release.sh pack ...}" > "$A/NOTICE" <<'EOF2' || exit 1
import re, sys
out, sec, title, block = [], None, None, None
for n, line in enumerate(open(sys.argv[1]), 1):
    line = line.rstrip('\n')
    if block is not None:
        if line == '```':
            out += ([title, '-' * len(title), ''] if title else []) + block + ['']
            title, block = None, None
        else:
            block.append(line)
    elif line.startswith('## '):
        sec = line[3:]
        if sec in ('Components', 'Texts'):
            h = 'Licence texts' if sec == 'Texts' else sec
            out += [h, '=' * len(h), '']
    elif sec in ('Header', 'Texts') and line.startswith('```'):
        block = []
    elif sec == 'Texts' and line.startswith('### '):
        title = line[4:]
    elif sec == 'Components' and line.startswith('|') and not re.match(r'\|\s*(component|---)\s*\|', line):
        c = [x.strip().replace('<br>', '\n    ') for x in line.strip().strip('|').split('|')]
        if len(c) != 5:
            sys.exit('pack: %s line %d: a component needs 5 cells' % (sys.argv[1], n))
        out += [c[0]] + ['  ' + (k + ': ' if k else '') + v for k, v in zip(('In this release', 'Licence', '', 'Source'), c[1:]) if v]
        out.append('')
if block is not None or not out or title:
    sys.exit('pack: %s: an unclosed block or a heading without text' % sys.argv[1])
print('\n'.join(out), end='')
EOF2
	{
		printf "mapple-assemble's libraries\\n===========================\\n\\n"
		"$A/mapple-assemble-macos" licenses
	} >> "$A/NOTICE" || { echo "pack: mapple-assemble licenses failed" >&2; exit 1; }
}

# The installer's images, made by the release's own assembler from these files and the IPSW (it is deterministic, so
# a phone makes the same bytes) and pinned in MANIFEST, so a recovery plan can name only these: the root for a fresh
# install's xnusys (root.simg, root.ranges) and the one for a 22 GiB xnusys (root-22.simg, root-22.ranges), with one
# payload. The assembler reads a signed manifest: a throwaway key signs this one for the run, and the image lines are
# left out of the root's UUID.
images() {
	local w s n f x
	w=$(mktemp -d)
	ssh-keygen -q -t ed25519 -N '' -C pack -f "$w/key"
	ssh-keygen -q -Y sign -f "$w/key" -n mapple-release "$H/MANIFEST"
	echo "open-mapple-release namespaces=\"mapple-release\" $(cut -d' ' -f1,2 "$w/key.pub")" > "$w/signers"
	for x in '' -22; do
		echo yes | "$A/mapple-assemble-macos" -release "$H" -allowed-signers "$w/signers" -ipsw "$1" \
			${ROOT_IPSW_XS:+-ipsw-xs "$ROOT_IPSW_XS"} -medium ${x:+-xnusys "${x#-}"} -out "$w/medium" -work "$w/work" ||
			{ rm -f "$H/MANIFEST.sig"; echo "pack: the assembler failed; its work is in $w" >&2; exit 1; }
		cmp -s "$w/medium/mtkloader.bin" "$A/mtkloader-split.bin" || { echo "pack: the medium's loader is not the release's" >&2; exit 1; }
		s=$(cat "$w"/medium/root.simg.??? | shasum -a 256 | cut -d' ' -f1)
		n=0
		for f in "$w"/medium/root.simg.???; do n=$((n + $(stat -f %z "$f"))); done
		{
			echo "image root $s $n root$x.simg"
			echo "image ranges $(sha "$w/medium/root.ranges") $(stat -f %z "$w/medium/root.ranges") root$x.ranges"
			[ -n "$x" ] || echo "image payload $(sha "$w/medium/xnup.bin") $(stat -f %z "$w/medium/xnup.bin") xnup.bin"
		} >> "$w/images"
		rm -rf "${w:?}/medium"
	done
	rm -f "$H/MANIFEST.sig"
	cat "$w/images" >> "$H/MANIFEST"
	rm -rf "${w:?}"
}

sign() {
	[ -f "$H/MANIFEST" ] || { echo "sign: no MANIFEST: pack first" >&2; exit 1; }
	ssh-keygen -Y sign -f "$1" -n mapple-release "$H/MANIFEST"
	echo "open-mapple-release namespaces=\"mapple-release\" $(cut -d' ' -f1,2 "$1.pub")" > "$H/allowed_signers.new"
	if cmp -s "$H/allowed_signers.new" "$H/allowed_signers"; then rm "$H/allowed_signers.new"
	else echo "allowed_signers.new: the key's line; commit it as allowed_signers if this is the release key"; fi
}

usage() { sed -n '2,20p' "$0"; exit 2; }
case ${1:-} in
pack) [ $# = 4 ] || { [ $# = 5 ] && [ "$5" = --rehearsal ]; } || usage; pack "$2" "$3" "$4" "${5:-}"; exit ;;
sign) [ $# = 2 ] || usage; sign "$2"; exit ;;
-h|--help) usage ;;
esac
[ -f "$H/MANIFEST" ] || { echo "no MANIFEST: this is not a release's checkout" >&2; exit 1; }
exec "$A/mapple-assemble-macos" -release "$H" "$@"
