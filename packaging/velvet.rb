# Template for Casks/velvet.rb in sayon999-d/homebrew-velvet.
# .github/workflows/release.yml updates version and sha256 on each release when HOMEBREW_TAP_TOKEN is set.
cask "velvet" do
  version "1.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/sayon999-d/Velvet/releases/download/v#{version}/Velvet-#{version}-AppleSilicon.dmg"
  name "Velvet"
  desc "Native, low-memory YouTube client"
  homepage "https://github.com/sayon999-d/Velvet"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates true
  depends_on macos: :sequoia
  depends_on arch: :arm64

  app "Velvet.app"

  # Velvet isn't notarized; clearing the flag spares Homebrew users the Gatekeeper prompt.
  postflight do
    system_command "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "#{appdir}/Velvet.app"]
  end

  caveats <<~EOS
    If macOS still blocks Velvet from opening because it is unsigned, run:
      xattr -cr /Applications/Velvet.app
  EOS

  uninstall quit: "com.subhash.Velvet"

  zap trash: [
    "~/Library/Application Support/Velvet",
    "~/Library/Application Support/com.subhash.Velvet",
    "~/Library/Caches/com.subhash.Velvet",
    "~/Library/Caches/VelvetUpdate",
    "~/Library/HTTPStorages/com.subhash.Velvet",
    "~/Library/Preferences/com.subhash.Velvet.plist",
    "~/Library/Saved Application State/com.subhash.Velvet.savedState",
  ]
end
