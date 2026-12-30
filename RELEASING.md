# Branches and releases

The project uses [git-flow AVH](https://github.com/petervanderdoes/gitflow-avh). Run `tool/setup_gitflow.sh` once in each clone, using Git Bash on Windows.

| Branch | Purpose |
| --- | --- |
| `main` | Released code. Every release has a signed `vX.Y.Z` tag. |
| `develop` | Next release |
| `feature/*`, `bugfix/*` | Start from and merge into `develop` |
| `release/*` | Start from `develop`, merge into `main` and `develop` |
| `hotfix/*` | Start from `main`, merge into `main` and `develop` |

## Release

```sh
git flow release start 0.2.0
# Set version: 0.2.0 in pubspec.yaml and add "# 0.2.0" to CHANGELOG.md
tool/verify.sh v0.2.0  # also updates example/pubspec.lock
git commit -am "Release 0.2.0"
git flow release finish -m "Release 0.2.0" 0.2.0
git push origin main develop v0.2.0
```

Use `git flow hotfix` in the same way for urgent fixes.

`finish` checks the version, changelog, formatting, analysis, tests and web build. If a check fails, nothing is merged or tagged. Fix the problem, commit and run `finish` again. The signature is checked after tagging and again before a version tag is pushed.

Run the checks at any time with `tool/verify.sh`. Check a tag with `git tag -v v0.2.0`.
