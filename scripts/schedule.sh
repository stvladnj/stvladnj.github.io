#!/bin/sh
# Publish a new service schedule: npm run schedule -- ~/Downloads/<Fr. Serge's file>.doc
# Word file → PDF (LibreOffice headless; a PDF is taken as-is), shows it,
# and on "y" commits ONLY the PDF to master and pushes it (goes live). Nothing else from
# staging is published: staging gets master merged in locally, and is not pushed.
set -e
[ -f "$1" ] || { echo "usage: npm run schedule -- <file.doc|.docx|.pdf>"; exit 1; }
src=$(realpath "$1")
cd "$(dirname "$0")/.."
[ -z "$(git status --porcelain)" ] || { echo "Working tree not clean, commit or stash first."; exit 1; }
git checkout -q master
git pull -q --ff-only

if [ "$(file -b --mime-type "$src")" = application/pdf ]; then
  cp "$src" src/files/schedule.pdf
else
  tmp=$(mktemp -d)
  # own profile dir: works even with a LibreOffice window open
  soffice -env:UserInstallation="file://$tmp/profile" --headless \
    --convert-to pdf --outdir "$tmp" "$src" >/dev/null 2>&1
  [ -f "$tmp"/*.pdf ] || { echo "LibreOffice couldn't convert $src"; rm -rf "$tmp"; exit 1; }
  cp "$tmp"/*.pdf src/files/schedule.pdf
  rm -rf "$tmp"
fi

xdg-open src/files/schedule.pdf >/dev/null 2>&1 &
printf 'Publish this PDF? [y/N] '
read ok
case $ok in [yY]*) ;; *) git checkout src/files/schedule.pdf; echo "Discarded."; exit 1;; esac

git commit -qm "Service schedule $(date +%Y-%m-%d)" src/files/schedule.pdf
git push -q
git checkout -q staging && git merge -q --no-edit master
echo "Published — live on stvladnj.org in a few minutes."
