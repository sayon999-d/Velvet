cask "viora" do
  arch arm: "AppleSilicon", intel: "Intel"

  version "1.3.4"
  sha256 arm:   "88625ab0e11de72a16479f6311200a593688b72ce4f1f6947d03a461be3bf847",
         intel: "b81d3ca156b6374d881a23fd004cfa3b4b87081818bf0f55ae5eaec784099272"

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
