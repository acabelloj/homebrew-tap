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

  binary "DesktopPet", target: "ErewhHorizon"

  # The release ships a bare, ad-hoc-signed Mach-O (no Apple Developer ID) plus a
  # SHA256 and an Ed25519 SSH signature, downloaded from desktop-pet-releases.
  # postflight mirrors install.sh:
  #   1. make the staged binary executable
  #   2. clear quarantine so Gatekeeper does not block launch
  #   3. stage the .sig next to the bin/ symlink so the app's verified badge and
  #      in-app updater keep working (the app reads CommandLine.arguments[0] + ".sig").
  #      It is optional — a missing .sig only disables those, the app still launches.
  #   4. register a LaunchAgent so erewh horizon runs now and at every login, pointing at
  #      the stable HOMEBREW_PREFIX/bin/ErewhHorizon symlink so it survives upgrades.
  # Keep `postflight`, deprecated as it is: Homebrew runs `postflight_steps` in a sandbox, where
  # macOS refuses `launchctl bootstrap`, so the app would neither start nor open at login.
  postflight do
    require "net/http"

    binary_link = "#{HOMEBREW_PREFIX}/bin/ErewhHorizon"

    set_permissions staged_path/"DesktopPet", "0755"

    system_command "/usr/bin/xattr",
                   args: ["-dr", "com.apple.quarantine", staged_path/"DesktopPet"],
                   sudo: false

    sig_url = "https://github.com/acabelloj/desktop-pet-releases/releases/download/v#{version}/DesktopPet.sig"
    sig_body = nil
    begin
      response = Net::HTTP.get_response(URI(sig_url))
      response = Net::HTTP.get_response(URI(response["location"])) if response.is_a?(Net::HTTPRedirection)
      sig_body = response.body if response.is_a?(Net::HTTPSuccess)
    rescue => e
      opoo "Could not fetch ErewhHorizon.sig (#{e.message}); the verified badge and in-app updater will be disabled."
    end

    # The same check install.sh and the updater make: the author's key, principal and namespace. A signature
    # that does not match refuses the install (the sha256 above already pins the bytes).
    if sig_body
      require "tempfile"
      Tempfile.create("erewh-horizon") do |allowed|
        allowed.puts "desktop-pet-releases " \
                     "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDYGbjWPI7digOGVbTkXh6SFtF/AW1P51lZopP4YOABY"
        allowed.flush
        Tempfile.create("erewh-horizon-sig") do |sig|
          sig.write(sig_body)
          sig.flush
          verified = system("/usr/bin/ssh-keygen", "-Y", "verify", "-f", allowed.path, "-I", "desktop-pet-releases",
                            "-n", "file", "-s", sig.path,
                            in: (staged_path/"DesktopPet").to_s, out: File::NULL, err: File::NULL)
          # Raise, not `odie`: Homebrew then takes the app out again, or puts the previous version back.
          unless verified
            raise ::Cask::CaskError, "ErewhHorizon.sig does not verify: the binary was not signed by the author."
          end
        end
      end
      File.write("#{binary_link}.sig", sig_body)
    end

    # An older copy under another label: retire its agent, so only one runs.
    ["com.acabelloj.erewh-horizon"].each do |old_label|
      system_command "/bin/launchctl",
                     args:         ["bootout", "gui/#{Process.uid}/#{old_label}"],
                     sudo:         false,
                     print_stderr: false,
                     must_succeed: false
      system_command "/bin/rm",
                     args: ["-f", "#{Dir.home}/Library/LaunchAgents/#{old_label}.plist"],
                     sudo: false
    end

    plist = "#{Dir.home}/Library/LaunchAgents/com.acabelloj.desktop-pet.plist"
    FileUtils.mkdir_p File.dirname(plist) # a new account has no LaunchAgents folder yet
    File.write(plist, <<~XML)
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
          <key>Label</key>
          <string>com.acabelloj.desktop-pet</string>
          <key>ProgramArguments</key>
          <array>
              <string>#{binary_link}</string>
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

    # Best-effort stop of any existing instance. On a fresh install nothing is
    # loaded yet, so bootout exits 3 ("No such process") — that is expected and
    # must not abort the install, hence must_succeed: false.
    system_command "/bin/launchctl",
                   args:         ["bootout", "gui/#{Process.uid}/com.acabelloj.desktop-pet"],
                   sudo:         false,
                   print_stderr: false,
                   must_succeed: false
    system_command "/bin/launchctl",
                   args: ["bootstrap", "gui/#{Process.uid}", plist],
                   sudo: false
  end

  uninstall_postflight_steps do
    remove "bin/ErewhHorizon.sig", base: :homebrew_prefix
  end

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
