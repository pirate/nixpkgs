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
  version = "1.14.30";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "ArchiveBox";
    repo = "abx-dl";
    rev = "4859fc7ed2efa8b6437458c2aa4bee72b6cab3cd";
    hash = "sha256-nPX+7/F1ZoRgf3L5Nm2tbxVvVY8lFpN/lccL/TWeWrQ=";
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
