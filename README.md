# mac-mini-bootstrap

Sets up a fresh Apple Silicon Mac from a private repository:

```sh
curl -fsSL https://raw.githubusercontent.com/timche/mac-mini-bootstrap/main/bootstrap.sh | bash
```

It installs Homebrew and the GitHub CLI, logs in to GitHub, clones the private repository and runs its `setup.sh`. Running it again updates the clone first.
