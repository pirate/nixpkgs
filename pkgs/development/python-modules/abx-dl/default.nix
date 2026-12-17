{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  pdm-backend,
  abxbus,
  abxpkg,
  abx-plugins,
  pydantic,
  pydantic-settings,
  platformdirs,
  requests,
  rich,
  rich-click,
  pytestCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "abx-dl";
  version = "1.14.29";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "ArchiveBox";
    repo = "abx-dl";
    rev = "e1602f98fac61a7bde575b27731feafbac4682d4";
    hash = "sha256-VuTtZDl2lYJZeg1P3LuIHOFSHN4vq8WfNraSwvVMr3Q=";
  };

  build-system = [
    pdm-backend
  ];

  dependencies = [
    abxbus
    abxpkg
    abx-plugins
    pydantic
    pydantic-settings
    platformdirs
    requests
    abx-plugins.psutil
    rich
    rich-click
  ];

  nativeCheckInputs = [
    pytestCheckHook
  ];

  # Tests invoke live network requests to download URLs for archiving
  doCheck = false;

  # abx_dl.config creates its CONFIG_DIR at import time; needs a writable HOME
  env.HOME = "/tmp";

  pythonImportsCheck = [ "abx_dl" ];

  meta = {
    changelog = "https://github.com/ArchiveBox/abx-dl/releases";
    description = "One-shot CLI downloader powered by the ArchiveBox plugin ecosystem";
    homepage = "https://github.com/ArchiveBox/abx-dl";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ philocalyst ];
    mainProgram = "abx-dl";
  };
})
