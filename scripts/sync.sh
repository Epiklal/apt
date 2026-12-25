#!/bin/sh
# Holt die .deb-Dateien der neuesten Releases aller Projekte nach site/pool und baut daraus
# die signierte Paketquelle (dists/stable/main). Aufruf:  scripts/sync.sh SITE-ORDNER SCHLUESSEL-ID
# Gibt "changed" oder "unchanged" aus.
set -eu
SITE=$1 KEYID=$2
ROOT=$(cd "$(dirname "$0")/.." && pwd)
KEEP=3                                   # so viele Versionen pro Paket behalten
mkdir -p "$SITE/pool"
# Paketliste und die Dateien drumherum, sonst kaemen Aenderungen an Startseite oder epiklal.sources nie an
stand() {
    (cd "$SITE" && { find pool -name '*.deb' | sort; cat index.html epiklal.sources epiklal-archive-keyring.gpg 2>/dev/null; } | md5sum)
}
before=$(stand)

grep -v '^\s*#' "$ROOT/projects.txt" | while read -r repo; do
    [ -n "$repo" ] || continue
    name=${repo#*/}
    mkdir -p "$SITE/pool/$name"
    tag=$(gh release view --repo "$repo" --json tagName -q .tagName 2>/dev/null) || { echo "  $repo: kein Release" >&2; continue; }
    gh release view "$tag" --repo "$repo" --json assets -q '.assets[].name' | grep '\.deb$' | while read -r deb; do
        [ -f "$SITE/pool/$name/$deb" ] && continue
        echo "  neu: $repo $tag $deb" >&2
        gh release download "$tag" --repo "$repo" --pattern "$deb" --dir "$SITE/pool/$name" --clobber
        dpkg-deb --info "$SITE/pool/$name/$deb" >/dev/null     # kaputte Datei -> Abbruch
    done
    # alte Versionen aufraeumen (pro Paketname nur die neuesten KEEP)
    for pkg in $(for f in "$SITE/pool/$name"/*.deb; do [ -f "$f" ] && dpkg-deb -f "$f" Package; done | sort -u); do
        for f in "$SITE/pool/$name"/*.deb; do
            [ -f "$f" ] || continue
            [ "$(dpkg-deb -f "$f" Package)" = "$pkg" ] && printf '%s %s\n' "$(dpkg-deb -f "$f" Version)" "$f"
        done | sort -V -r -k1,1 | tail -n +$((KEEP + 1)) | cut -d' ' -f2- | xargs -r rm -f
    done
done

cp "$ROOT/epiklal-archive-keyring.gpg" "$ROOT/epiklal.sources" "$SITE/"
python3 "$ROOT/scripts/index.py" "$SITE" > "$SITE/index.html"
after=$(stand)
if [ "$before" = "$after" ] && [ -f "$SITE/dists/stable/InRelease" ]; then
    echo unchanged
    exit 0
fi

cd "$SITE"
rm -rf dists
for arch in amd64 arm64 all; do
    d=dists/stable/main/binary-$arch
    mkdir -p "$d"
    # Architektur-unabhaengige Pakete (all) stehen in jeder Liste
    apt-ftparchive --arch "$arch" packages pool > "$d/Packages"
    gzip -9kf "$d/Packages"
    xz -9kf "$d/Packages"
done
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin=Epiklal \
    -o APT::FTPArchive::Release::Label=Epiklal \
    -o APT::FTPArchive::Release::Suite=stable \
    -o APT::FTPArchive::Release::Codename=stable \
    -o APT::FTPArchive::Release::Architectures="amd64 arm64 all" \
    -o APT::FTPArchive::Release::Components=main \
    -o APT::FTPArchive::Release::Description="Pakete von Epiklal: splitplay, lintask, multitheme, jellyfin-client-lite, keytrid" \
    release dists/stable > Release.tmp
mv Release.tmp dists/stable/Release
gpg --batch --yes --local-user "$KEYID" --clearsign -o dists/stable/InRelease dists/stable/Release
gpg --batch --yes --local-user "$KEYID" -abs -o dists/stable/Release.gpg dists/stable/Release

touch .nojekyll
echo changed
