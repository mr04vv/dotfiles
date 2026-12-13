final: prev:

# nixpkgs' mise (2026.11.6) is built with native-tls, which cannot fetch the
# Sigstore TUF root (TLS 1.3 only), so aqua attestation checks fail:
# https://github.com/jdx/mise/issues/16409 (fixed in v2026.12.2).
# Use the official prebuilt binary until nixpkgs catches up; drop this overlay then.
# Darwin only: the Linux binaries would need patchelf and no Linux host needs this yet.
let
  version = "2026.12.7";

  sources = {
    "aarch64-darwin" = {
      platform = "macos-arm64";
      hash = "sha256-fL0FWCgu8hRgFEteDxKksv3PK8hrlY3YH38qIebbaow=";
    };
    "x86_64-darwin" = {
      platform = "macos-x64";
      hash = "sha256-GtzLZaMNTHhbFKwwOLodwdHt5xjnlCouOW1oKUKTUPE=";
    };
  };

  src = sources.${prev.stdenv.hostPlatform.system} or null;
in
prev.lib.optionalAttrs (src != null) {
  mise = final.stdenv.mkDerivation {
    pname = "mise";
    inherit version;

    src = final.fetchurl {
      url = "https://github.com/jdx/mise/releases/download/v${version}/mise-v${version}-${src.platform}.tar.gz";
      inherit (src) hash;
    };

    sourceRoot = "mise";

    # Keep the upstream code signature intact.
    dontFixup = true;

    installPhase = ''
      mkdir -p $out
      cp -r bin man share $out/
    '';

    meta = {
      description = "Polyglot runtime manager (official prebuilt binary)";
      homepage = "https://mise.jdx.dev";
      license = final.lib.licenses.mit;
      mainProgram = "mise";
    };
  };
}
