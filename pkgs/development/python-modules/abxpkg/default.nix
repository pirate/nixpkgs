{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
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

  src = fetchFromGitHub {
    owner = "ArchiveBox";
    repo = "abxpkg";
    rev = "f16c2a227310fd73f6d8b9f46cb8e632b795f937";
    hash = "sha256-wy8Cne5h6wqpKxufcEN8OXU8o3ryfxQm9imaRbxI31w=";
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
