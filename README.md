# acabelloj/homebrew-tap

Homebrew tap for my personal macOS apps.

## Available casks

| Cask | Description |
|------|-------------|
| [`erewh-horizon`](Casks/erewh-horizon.rb) | Living worlds on your desktop ([erewh.com/horizon](https://erewh.com/horizon)) |
| [`desktop-pet`](Casks/desktop-pet.rb) | Renamed to `erewh-horizon`: see [Moving from desktop-pet](#moving-from-desktop-pet) |

## Install

You need [Homebrew](https://brew.sh) installed first.

```sh
brew install --cask acabelloj/tap/erewh-horizon
```

Homebrew adds the tap automatically. Use the full name (`acabelloj/tap/…`):
installing by full name also tells Homebrew you trust that cask, so it runs
its install step. A short name such as `brew install erewh-horizon` only
works once you have trusted the tap.

`acabelloj/tap` is shorthand for this repository (`acabelloj/homebrew-tap`).

### In a Brewfile

```ruby
tap "acabelloj/tap"
cask "acabelloj/tap/erewh-horizon"
```

Then run `brew bundle`.

### If you're asked to trust the tap

Homebrew won't load a cask from a tap you haven't trusted. Run one of these
once, then install again:

```sh
brew trust --cask acabelloj/tap/erewh-horizon   # just this cask
brew trust acabelloj/tap                        # every cask in this tap
```

## Upgrade & uninstall

```sh
brew upgrade --cask erewh-horizon          # update to the latest release
brew uninstall --cask erewh-horizon        # remove the app
brew uninstall --zap --cask erewh-horizon  # also remove its leftover files
```

## Moving from desktop-pet

Desktop Pet is now **Erewh Horizon**. `brew upgrade` keeps an existing
`desktop-pet` install up to date for now, but that cask is being retired.
Switch once:

```sh
brew uninstall --cask desktop-pet
brew install --cask acabelloj/tap/erewh-horizon
```

Use plain `uninstall`, not `--zap`: your settings and worlds stay where they
are, and Erewh Horizon picks them up. The two casks can't be installed
side by side.

## Documentation

`brew help`, `man brew`, or [Homebrew's documentation](https://docs.brew.sh).
