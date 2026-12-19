# Until erewh-releases' first release, this cask installs 1.6.0 from desktop-pet-releases: the same
# signed binary as the desktop-pet cask, named ErewhHorizon, and started at login under the label
# 1.6.0 knows (com.acabelloj.desktop-pet), so its Quit stops it. The next release replaces this file.
cask "erewh-horizon" do
  version "1.6.0"
  sha256 "ac682c5699c074f61ae257dfb227b4a5046466eb543567063eac4978a4be1c34"

  url "https://github.com/acabelloj/desktop-pet-releases/releases/download/v#{version}/DesktopPet"
  name "erewh horizon"
  desc "Living worlds on your desktop"
  homepage "https://erewh.com/horizon"

  # The same app as the old `desktop-pet` cask, which stays (deprecated) for copies installed with it.
  conflicts_with cask: "desktop-pet"
  depends_on arch: :arm64 # Apple Silicon only
  depends_on macos: :ventura # macOS 13+

  # The release ships a bare, ad-hoc-signed Mach-O (no Apple Developer ID) plus an Ed25519 SSH
  # signature. The script below does what the project's install.sh does:
  #   1. clears quarantine, so Gatekeeper does not block launch
  #   2. puts the .sig beside the binary, for the app's verified badge, and checks it. A missing
  #      .sig only turns the badge off; one that does not match stops the install before anything starts.
  #   3. registers a LaunchAgent, so the app runs now and at every login. It names this version's own
  #      folder, since Homebrew links bin/ only after the script; each upgrade writes it again.
  # An installer script, not `postflight_steps`: Homebrew runs those in a sandbox, where macOS refuses
  # `launchctl bootstrap`.
  generated_script "register.sh", content: <<~SH
    #!/bin/bash
    set -euo pipefail
    cd "$(dirname "$0")"
    binary="$PWD/DesktopPet"
    label="com.acabelloj.desktop-pet"
    domain="gui/$(/usr/bin/id -u)"
    agents="$HOME/Library/LaunchAgents"
    plist="$agents/$label.plist"

    /bin/chmod 0755 "$binary"
    /usr/bin/xattr -dr com.apple.quarantine "$binary"

    if /usr/bin/curl -fsSL --retry 2 --max-time 60 -o "$binary.sig" "https://github.com/acabelloj/desktop-pet-releases/releases/download/v#{version}/DesktopPet.sig"; then
      echo "desktop-pet-releases ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDYGbjWPI7digOGVbTkXh6SFtF/AW1P51lZopP4YOABY" >allowed_signers
      verify=(/usr/bin/ssh-keygen -Y verify -f allowed_signers -I desktop-pet-releases -n file -s "$binary.sig")
      if "${verify[@]}" <"$binary" >/dev/null 2>&1; then
        echo "Signature verified."
      else
        echo "DesktopPet.sig does not verify: the binary was not signed by the author." >&2
        exit 1
      fi
    else
      /bin/rm -f "$binary.sig"
      echo "Could not fetch DesktopPet.sig; the verified badge will be off." >&2
    fi

    /bin/mkdir -p "$agents" # a new account has no LaunchAgents folder yet
    # An older copy under another label: retire its agent, so only one runs.
    old="com.acabelloj.erewh-horizon"
    /bin/launchctl bootout "$domain/$old" 2>/dev/null || true
    /bin/rm -f "$agents/$old.plist"

    /bin/launchctl bootout "$domain/$label" 2>/dev/null || true
    /bin/cat >"$plist" <<XML
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
        <key>Label</key>
        <string>$label</string>
        <key>ProgramArguments</key>
        <array>
            <string>$binary</string>
        </array>
        <key>RunAtLoad</key>
        <true/>
        <key>KeepAlive</key>
        <true/>
        <key>StandardOutPath</key>
        <string>/tmp/erewh-horizon.log</string>
        <key>StandardErrorPath</key>
        <string>/tmp/erewh-horizon.err</string>
    </dict>
    </plist>
    XML

    # launchd can still be stopping the copy before this one: try for a few seconds.
    for _ in 1 2 3 4 5; do
      if /bin/launchctl bootstrap "$domain" "$plist" 2>/dev/null; then exit 0; fi
      /bin/sleep 1
    done
    if /bin/launchctl bootstrap "$domain" "$plist"; then exit 0; fi
    /bin/rm -f "$plist"
    echo "macOS did not start erewh horizon." >&2
    exit 1
  SH
  installer script: "register.sh"
  binary "DesktopPet", target: "ErewhHorizon"

  uninstall launchctl: [
              "com.acabelloj.desktop-pet",
              "com.acabelloj.erewh-horizon",
              "com.erewh.horizon",
            ],
            quit:      [
              "com.acabelloj.desktop-pet",
              "com.erewh.horizon",
            ],
            delete:    [
              "~/Library/LaunchAgents/com.acabelloj.desktop-pet.plist",
              "~/Library/LaunchAgents/com.acabelloj.erewh-horizon.plist",
              "~/Library/LaunchAgents/com.erewh.horizon.plist",
            ]

  zap trash: [
    "~/.desktop-pet",
    "~/.erewh-horizon",
    "~/Library/LaunchAgents/com.acabelloj.desktop-pet.plist",
    "~/Library/LaunchAgents/com.acabelloj.erewh-horizon.plist",
    "~/Library/LaunchAgents/com.erewh.horizon.plist",
  ]

  caveats <<~EOS
    erewh horizon runs as a background menu-bar app and was registered to launch at
    login. Look for the menu-bar icon to control it.

    To update, use this command (1.6.0's own "Copy command" button gives the old cask's name):
      brew upgrade --cask acabelloj/tap/erewh-horizon

    It needs Accessibility and Screen Recording permissions for full functionality.
    See: #{homepage}
  EOS
end
