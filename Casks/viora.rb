cask "viora" do
  arch arm: "AppleSilicon", intel: "Intel"

  version "1.3.5"
  sha256 arm:   "bf8e8767d461946d10619d3fa8cde2896da086ed3b8430df37f84d9caa240484",
         intel: "b439b0fdc277e8176ffc111627452f59a38c585ee1174889adb1567d9177c29f"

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
