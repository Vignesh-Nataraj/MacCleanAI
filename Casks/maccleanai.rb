cask "maccleanai" do
  version :latest
  sha256 :no_check

  url "https://github.com/Vignesh-Nataraj/MacCleanAI/releases/latest/download/MacCleanAI.zip"
  name "MacCleanAI"
  desc "Open source macOS maintenance and cleanup app"
  homepage "https://github.com/Vignesh-Nataraj/MacCleanAI"

  auto_updates true
  depends_on macos: ">= :sonoma"

  app "MacCleanAI.app"

  caveats <<~EOS
    This community release is not signed or notarized. If Gatekeeper blocks the first launch,
    Control-click MacCleanAI.app in Finder, choose Open, and confirm after reviewing the source.
  EOS
end
