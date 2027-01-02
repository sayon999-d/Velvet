cask "viora" do
  arch arm: "AppleSilicon", intel: "Intel"

  version "1.3.3"
  sha256 arm:   "aeab1debfc76a988836918541d242cb01e1cc5a2a7cdb8bc9c9c1ddcb826380d",
         intel: "2eb710f186f78b5c91ae2c9dcfd4acfc59da33dc2f5c2e46b8feb928f17277d2"

  url "https://github.com/sayon999-d/viora/releases/download/v#{version}/Viora-#{version}-#{arch}.dmg"
  name "Viora"
  desc "Native macOS YouTube desktop client"
  homepage "https://github.com/sayon999-d/viora"

  auto_updates true
  depends_on macos: ">= :sequoia"

  app "Viora.app"

  zap trash: [
    "~/Library/Application Support/viora",
    "~/Library/Caches/com.sayon.viora",
    "~/Library/Preferences/com.sayon.viora.plist",
    "~/Library/Saved Application State/com.sayon.viora.savedState",
  ]
end
