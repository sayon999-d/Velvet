cask "viora" do
  arch arm: "AppleSilicon", intel: "Intel"

  version "1.3.2"
  sha256 arm:   "d65a06d8f5c69d9032ab99892c96336550952914aa801545436eb1c5742a33b1",
         intel: "6766a821106652ede97ac528507f6600ee2719241584dea1229ed9b5d7345fa5"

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
