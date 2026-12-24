# mac-mini-bootstrap

Sets up a fresh Apple Silicon Mac from the private repository `timche/mac-mini`:

```sh
curl -fsSL https://raw.githubusercontent.com/timche/mac-mini-bootstrap/main/bootstrap.sh | bash
```

It installs Homebrew and `gh`, logs in to GitHub, clones the repository to `~/.mac-mini` and runs its `setup.sh`. It only works for an account with access to that repository.

This repository is public, so nothing about the Mac itself belongs here. The test is in the private repository's CI.
