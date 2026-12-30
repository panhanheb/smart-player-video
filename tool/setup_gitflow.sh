#!/usr/bin/env bash
# Run once per clone. Changes only this repository's git config.
# Optional: SIGNING_KEY=/path/to/key.pub tool/setup_gitflow.sh
set -euo pipefail
cd "$(dirname "$0")/.."

key=${SIGNING_KEY:-}
if [ -z "$key" ]; then
  for k in ~/.ssh/id_ed25519.pub ~/.ssh/id_rsa.pub; do
    if [ -f "$k" ]; then key=$k; break; fi
  done
fi
[ -f "$key" ] || { echo "No SSH public key found. Set SIGNING_KEY." >&2; exit 1; }
email=$(git config user.email) || { echo "Set git user.email first." >&2; exit 1; }

# A fresh clone has only one local branch.
for b in main develop; do
  git show-ref --verify --quiet "refs/heads/$b" ||
    git branch --track "$b" "origin/$b" 2>/dev/null || git branch "$b"
done

git config gitflow.branch.master main
git config gitflow.branch.develop develop
for p in feature bugfix release hotfix support; do
  git config "gitflow.prefix.$p" "$p/"
done
git config gitflow.prefix.versiontag v
git config gitflow.path.hooks .githooks
git config core.hooksPath .githooks

# Signed tags, using an SSH key instead of GPG.
signers=$(git rev-parse --absolute-git-dir)/allowed_signers
printf '%s %s\n' "$email" "$(cut -d' ' -f1,2 "$key")" > "$signers"
git config gpg.format ssh
git config user.signingkey "$key"
git config gpg.ssh.allowedSignersFile "$signers"
git config tag.gpgSign true
git config gitflow.release.finish.sign true
git config gitflow.hotfix.finish.sign true
echo "git-flow ready. Release tags are signed with $key"
