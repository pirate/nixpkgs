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
    rev = "9757d4c14c187e421afdc9ba15beba76116850eb";
    hash = "sha256-l8IBMDLcI5o3MrZEVJeMFamxurxTHtkD9S1B6lyt7ks=";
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
