cask "viora" do
  arch arm: "AppleSilicon", intel: "Intel"

  version "1.3.0"
  sha256 arm:   "c5ad5f83afcba3d23265148bb9e449da29993f74fdef2dc0fdd43ad20c3a9378",
         intel: "e6d86b1c9ee4559df9231aa7f89c70fd36a3d3522e82901026775db909361e08"

  url "https://github.com/sayon999-d/viora/releases/download/v#{version}/Viora-#{version}-#{arch}.dmg"
  name "Viora"
  desc "Native macOS YouTube desktop client"
  homepage "https://github.com/sayon999-d/viora"

  depends_on macos: ">= :sequoia"

  app "Viora.app"

  zap trash: [
    "~/Library/Application Support/viora",
    "~/Library/Caches/com.sayon.viora",
    "~/Library/Preferences/com.sayon.viora.plist",
    "~/Library/Saved Application State/com.sayon.viora.savedState",
  ]
end
