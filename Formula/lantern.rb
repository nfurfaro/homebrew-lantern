# Draft Homebrew formula for Open Lantern.
#
# Publish in a tap repo (e.g. github.com/nfurfaro/homebrew-lantern at
# Formula/lantern.rb) so users install via:
#
#   brew install nfurfaro/lantern/lantern
#
# Before publishing a tagged release (e.g. v0.2.0):
#   1. Tag and run .github/workflows/release.yml to build macOS + Linux tarballs.
#   2. Copy the SHA-256 digests from the release's SHA256SUMS into this formula.
#
# Local test from source before a release tag exists:
#   brew install --HEAD --build-from-source ./deploy/homebrew/lantern.rb
class Lantern < Formula
  desc "Offline zero-JS community check-in board, mutual-aid hub, and LoRa radio sync bridge"
  homepage "https://openlantern.ca"
  version "0.1.1"
  license any_of: ["MIT", "Apache-2.0"]

  head do
    url "https://github.com/nfurfaro/open-lantern.git", branch: "main"
    depends_on "rust" => :build
  end

  on_macos do
    on_arm do
      url "https://github.com/nfurfaro/open-lantern/releases/download/v#{version}/lantern-v#{version}-aarch64-apple-darwin.tar.gz"
      sha256 "3efb833affac99224b888496cd3d4cfd6a24b4fa50170be114e08246e1c62219"
    end
    on_intel do
      url "https://github.com/nfurfaro/open-lantern/releases/download/v#{version}/lantern-v#{version}-x86_64-apple-darwin.tar.gz"
      sha256 "be8840ac48ce17f494036b5f389e2b2ef33b0adf72a8f1017903494d27400e18"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/nfurfaro/open-lantern/releases/download/v#{version}/lantern-v#{version}-aarch64-unknown-linux-musl.tar.gz"
      sha256 "bad6878bd611d92c2aa15f32feef5599ac36642c401c1275527743c2729d2974"
    end
    on_intel do
      url "https://github.com/nfurfaro/open-lantern/releases/download/v#{version}/lantern-v#{version}-x86_64-unknown-linux-musl.tar.gz"
      sha256 "bdecffb8e623dc099434041afb1b1fc5469d9a066aae29e4db2778e7b6b7fd1b"
    end
  end

  def install
    if build.head?
      system "cargo", "install", *std_cargo_args(path: "crates/lantern")
    else
      bin.install "lantern"
    end
    doc.install "README.md", "LICENSE-MIT", "LICENSE-APACHE"
  end

  service do
    run [
      opt_bin/"lantern",
      "--init",
      "--vault", var/"lantern/lantern.enc",
      "--listen", "127.0.0.1:8080",
    ]
    keep_alive true
    working_dir var
    log_path var/"log/lantern.log"
    error_log_path var/"log/lantern.log"
  end

  def caveats
    <<~EOS
      Quick start (foreground):
        lantern --init --vault "#{var}/lantern/lantern.enc" --hall-name "Community Hall" --listen 127.0.0.1:8080

      Or run in the background via launchd:
        brew services start lantern

      Open the board at http://127.0.0.1:8080/ and staff desk at http://127.0.0.1:8080/desk.
      Your 0600 Desk PIN is stored in:
        #{var}/lantern/lantern.enc.desk

      USB LoRa radios on macOS appear as /dev/cu.usbmodem* or /dev/cu.usbserial*.
      To serve nearby phones offline from a Mac, bind --listen 0.0.0.0:8080 behind a
      small travel router (macOS does not host an offline captive-portal AP natively).
    EOS
  end

  test do
    assert_match "Offline zero-JS Community Hub", shell_output("#{bin}/lantern --help")
    fleet_dir = testpath/"fleet"
    system bin/"lantern", "--init-fleet", fleet_dir, "--halls", "Pine Ridge,Oak School"
    assert_predicate fleet_dir/"01-pine-ridge/lantern.enc", :exist?
    assert_predicate fleet_dir/"02-oak-school/lantern.enc", :exist?
  end
end
