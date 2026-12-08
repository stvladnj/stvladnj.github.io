#!/bin/sh
# Publish a new service schedule: npm run schedule -- ~/Downloads/schedule.pdf
# (PDF made from Fr. Serge's Word file via Google Docs → Print to PDF.)
# Shows it, and on "y" commits to staging and pushes staging + master (goes live).
set -e
[ -f "$1" ] || { echo "usage: npm run schedule -- <file.pdf>"; exit 1; }
t=$(file -b --mime-type "$1")
[ "$t" = application/pdf ] || { echo "$1 is $t, not a PDF — print it to PDF from Google Docs first"; exit 1; }
cd "$(dirname "$0")/.."
git checkout -q staging
git pull -q --ff-only

cp "$1" src/files/schedule.pdf
evince src/files/schedule.pdf >/dev/null 2>&1 &   # not xdg-open: it picked LibreOffice
printf 'Publish this PDF? [y/N] '
read ok
[ "$ok" = y ] || { git checkout src/files/schedule.pdf; echo "Discarded."; exit 1; }

git commit -qm "Service schedule $(date +%Y-%m-%d)" src/files/schedule.pdf
git push -q
git checkout -q master && git merge -q --ff-only staging && git push -q
git checkout -q staging
echo "Published — live on stvladnj.org in a few minutes."
