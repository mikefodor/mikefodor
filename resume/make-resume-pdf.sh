#!/usr/bin/env bash
# Build a private PDF of the resume with phone and email added.
# The source Markdown file is never modified, so it stays safe to publish on GitHub.
#
# Usage:
#   ./make-resume-pdf.sh [-i resume.md] [-o output.pdf]
#
# Phone and email come from RESUME_PHONE / RESUME_EMAIL if set,
# otherwise you are prompted for them (keeps them out of shell history).
#
# Requires: pandoc, plus a PDF engine (brew install pandoc; brew install --cask basictex)

set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
input="$script_dir/resume.md"
output="$HOME/Documents/resume.pdf"   # outside any git repo by default

while getopts "i:o:h" opt; do
  case "$opt" in
    i) input="$OPTARG" ;;
    o) output="$OPTARG" ;;
    h) sed -n '2,12p' "$0"; exit 0 ;;
    *) exit 1 ;;
  esac
done

command -v pandoc >/dev/null || { echo "pandoc not found: brew install pandoc" >&2; exit 1; }
[[ -f "$input" ]] || { echo "Input not found: $input" >&2; exit 1; }

phone="${RESUME_PHONE:-}"
email="${RESUME_EMAIL:-}"
[[ -n "$phone" ]] || read -rp "Phone: " phone
[[ -n "$email" ]] || read -rp "Email: " email

tmp="$(mktemp -t resume.XXXXXX).md"
trap 'rm -f "$tmp"' EXIT

# Insert the contact lines right after the name heading (first "# " line and its blank line).
awk -v phone="$phone" -v email="$email" '
  !done && /^# / { print; heading=1; next }
  heading && /^$/ {
    print
    if (email != "") print "- Email: [" email "](mailto:" email ")"
    if (phone != "") print "- Phone: " phone
    heading=0; done=1; next
  }
  { print }
' "$input" > "$tmp"

pandoc "$tmp" -o "$output" -V geometry:margin=0.75in -V colorlinks=true

echo "Wrote $output"
echo "Source left unchanged: $input"
