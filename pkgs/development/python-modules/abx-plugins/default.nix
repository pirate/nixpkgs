{
  lib,
  buildPythonPackage,
  fetchPypi,
  fetchFromGitHub,
  hatchling,
  abxbus,
  abxpkg,
  certifi,
  psutil,
  warcio,
  imagesize,
  httpx,
  rich-click,
  requests,
  uv,
  websockets,
  pytestCheckHook,
}:

let
  psutilForPlugins =
    if lib.versionAtLeast psutil.version "7.2.1" && psutil.version != "7.2.2" then
      psutil
    else
      psutil.overridePythonAttrs (oldAttrs: rec {
        version = "7.2.1";
        src = fetchPypi {
          pname = oldAttrs.pname;
          inherit version;
          hash = "sha256-91g67FkEhbQ8pgHdnOoNzWW9e7IdMO9N2/Tqa17RvdM=";
        };
        meta = oldAttrs.meta // {
          changelog = "https://github.com/giampaolo/psutil/blob/release-${version}/HISTORY.rst";
        };
      });
in

buildPythonPackage (finalAttrs: {
  pname = "abx-plugins";
  version = "1.14.67";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "ArchiveBox";
    repo = "abx-plugins";
    rev = "250431c0b6e31169903da4e9ec5fd53c671e4a9f";
    hash = "sha256-BbEBStDMWC6bKQsMd+4b7h2cy+nVoNA1Fyc6DDX/OnA=";
  };

  build-system = [
    hatchling
  ];

  dependencies = [
    abxbus
    abxpkg
    certifi
    imagesize
    psutilForPlugins
    warcio
    rich-click
    uv
  ];

  passthru.psutil = psutilForPlugins;

  optional-dependencies.opencode = [
    httpx
    requests
    websockets
  ];

  nativeCheckInputs = [
    pytestCheckHook
  ];

  # Tests invoke live network requests to resolve plugin binary downloads
  doCheck = false;

  pythonImportsCheck = [ "abx_plugins" ];

  meta = {
    changelog = "https://github.com/ArchiveBox/abx-plugins/releases";
    description = "ArchiveBox-compatible plugin suite with hooks, configs, and binary manifests for Chrome, yt-dlp, wget, and more";
    homepage = "https://github.com/ArchiveBox/abx-plugins";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ philocalyst ];
  };
})
