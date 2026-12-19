cask "maccleanai" do
  version "0.1.2"
  sha256 "39560394a9f1d90606cca1c4b86d65926e2aeccb1746c4cf63f87a7014a41f05"

  url "https://github.com/Vignesh-Nataraj/MacCleanAI/releases/download/v#{version}/MacCleanAI.zip"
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
