#!/usr/bin/env bash
# ABOUTME: Installs Ubuntu packages on a GitHub-hosted runner without letting one slow mirror use up the job.
# ABOUTME: Limits how long each download attempt may take and moves to the other Ubuntu mirror when it runs out.
#
# apt leaves a mirror only when a connection fails or goes silent. One that
# trickles at 100 kB/s does neither, so its own timeout and retries never act
# and the limit has to come from outside (#11418). Packages that finished
# downloading stay in apt's cache, so a later attempt only fetches the rest.

set -euo pipefail

if (( $# == 0 )); then
  echo "Usage: install_apt_packages.sh <package>..." >&2
  exit 64
fi

readonly sources=/etc/apt/sources.list.d/ubuntu.sources
readonly mirror_list=/etc/apt/apt-mirrors.txt
readonly public_archive=https://archive.ubuntu.com/ubuntu/
readonly azure_mirror=http://azure.archive.ubuntu.com/ubuntu/

# Over 40 healthy runs the slowest took 27 s to update and 130 s to download.
update_limit=60s
download_limit=180s
readonly max_attempts=4

# Reading only Ubuntu's source keeps an error from the image's
# packages.microsoft.com source, which none of these packages use, from
# failing the update.
readonly apt=(
  apt-get
  -o "Dir::Etc::sourcelist=$sources"
  -o Dir::Etc::sourceparts=/dev/null
)

current_mirror() {
  awk 'NF { print $1; exit }' "$mirror_list"
}

# --error-on=any: by default apt reports an unreachable index as a warning and
# exits 0, and the download then asks for versions the mirror has dropped.
download() {
  sudo timeout --kill-after=10s "$update_limit" \
    "${apt[@]}" --error-on=any update &&
    sudo timeout --kill-after=10s "$download_limit" \
      "${apt[@]}" install -y --no-install-recommends --download-only "$@"
}

sudo python3 "$(dirname "${BASH_SOURCE[0]}")/use_ubuntu_archive_mirror.py" \
  --mirror-list "$mirror_list" "$sources"

for (( attempt = 1; attempt <= max_attempts; attempt++ )); do
  if (( attempt == max_attempts )); then
    # No other mirror is left to try, so a slow install beats none.
    update_limit=180s
    download_limit=600s
  fi
  mirror="$(current_mirror)"
  echo "Attempt $attempt of $max_attempts: downloading packages from $mirror"
  if download "$@"; then
    # Nothing limits this step: killing dpkg halfway breaks the system.
    sudo "${apt[@]}" install -y --no-install-recommends --no-download "$@"
    exit
  fi

  echo "::warning title=Package download did not finish::Attempt $attempt of $max_attempts from $mirror ran out of time or hit the apt error logged above."
  if [[ "$mirror" == "$public_archive" ]]; then
    next_mirror="$azure_mirror"
  else
    next_mirror="$public_archive"
  fi
  printf '%s\tpriority:1\n' "$next_mirror" | sudo tee "$mirror_list" > /dev/null
done

echo "::error title=Ubuntu packages not installed::No test or build has run. If the log shows an apt error about a package, fix the package list; otherwise the Ubuntu mirrors are slow, so re-run the job later."
exit 1
