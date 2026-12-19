cask "maccleanai" do
  version "0.1.1"
  sha256 "29e9d9787cb66c085856109e2bd353641475b8f267200f2ecb86f3817c72615a"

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
