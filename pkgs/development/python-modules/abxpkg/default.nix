{
  lib,
  buildPythonPackage,
  fetchPypi,
  hatchling,
  click,
  packaging,
  platformdirs,
  pydantic,
  rich-click,
  typing-extensions,
  pytestCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "abxpkg";
  version = "1.13.214";
  pyproject = true;

  src = fetchPypi {
    inherit (finalAttrs) pname version;
    hash = "sha256-8cPqiX1UyRPcngUPwpLqwxGAeg2WXpzTHUUkN2oCRVg=";
  };

  build-system = [
    hatchling
  ];

  dependencies = [
    click
    packaging
    platformdirs
    pydantic
    rich-click
    typing-extensions
  ];

  nativeCheckInputs = [
    pytestCheckHook
  ];

  # Tests invoke package manager CLIs (apt, brew, npm) not available in the sandbox
  doCheck = false;

  pythonImportsCheck = [ "abxpkg" ];

  meta = {
    changelog = "https://github.com/ArchiveBox/abxpkg/releases";
    description = "Modern Python library for detecting and managing system dependencies via apt, brew, pip, and npm";
    homepage = "https://github.com/ArchiveBox/abxpkg";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ philocalyst ];
  };
})
