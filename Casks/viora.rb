cask "viora" do
  arch arm: "AppleSilicon", intel: "Intel"

  version "1.3.1"
  sha256 arm:   "68319bebdc7c4706003cf7f054e6d084c7ddc48c9835bb1dd47bc2dd91099aa4",
         intel: "b95cba1d34f7220482a7df65d2005d664651dc6129af5fdb2c377fb2357ef27b"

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
