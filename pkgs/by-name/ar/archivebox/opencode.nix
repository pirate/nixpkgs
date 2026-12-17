# abx-plugins 1.14.67 requires the 1.x server API. Use the same native
# distribution and integrity hashes as its OpenCode installer.
{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  versionCheckHook,
  writableTmpDirAsHomeHook,
}:
let
  targets = {
    aarch64-darwin = {
      name = "darwin-arm64";
      hash = "sha512-0MbSbKkmwVHtgP31GJyyECe6QVy4T7W4Wp7s2TsmXHTPPyf01ne3dWSX97X9dkNK28Lc6kt+zMPQUP/9GgDLZg==";
    };
    aarch64-linux = {
      name = "linux-arm64";
      hash = "sha512-u2HFRI6v1nNMVKiV34An8XrGBxJeZ+RCg2tYu3SqlGODKqKsr5RoEbaX1tnsfGb+rETh9AJVX9kS8dSZXPufsA==";
    };
    x86_64-linux = {
      name = "linux-x64-baseline";
      hash = "sha512-9kA+st3XXtCXMPx5f3Ld1u19uoHTO2u2Btt8a2cqhJ4GIqVbD1mXLevj3LHFEmtuQoFGk+UstGnl38sCqXj5sQ==";
    };
  };
  target = targets.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "opencode";
  version = "1.19.5";

  src = fetchurl {
    url = "https://registry.npmjs.org/opencode-${target.name}/-/opencode-${target.name}-${finalAttrs.version}.tgz";
    inherit (target) hash;
  };

  nativeBuildInputs = lib.optional stdenvNoCC.hostPlatform.isLinux autoPatchelfHook;
  # Bun stores its JavaScript payload at the end of the executable.
  dontStrip = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 bin/opencode $out/bin/opencode
    runHook postInstall
  '';

  doInstallCheck = true;
  versionCheckKeepEnvironment = [ "HOME" ];
  versionCheckProgramArg = "--version";
  nativeInstallCheckInputs = [
    writableTmpDirAsHomeHook
    versionCheckHook
  ];
  meta = {
    mainProgram = "opencode";
    platforms = builtins.attrNames targets;
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
