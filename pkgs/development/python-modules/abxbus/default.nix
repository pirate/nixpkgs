{
  lib,
  buildPythonPackage,
  fetchPypi,
  uv-build,
  pydantic,
  typing-extensions,
  uuid7,
  pytestCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "abxbus";
  version = "2.5.109";
  pyproject = true;

  src = fetchPypi {
    inherit (finalAttrs) pname version;
    hash = "sha256-S2FWFEE9Z9giFvbj7tK3y7Ie6G/EA78FV+0wO5VNWBA=";
  };

  build-system = [
    uv-build
  ];

  dependencies = [
    pydantic
    typing-extensions
    uuid7
  ];

  nativeCheckInputs = [
    pytestCheckHook
  ];

  # Tests require optional bridge integrations (redis, nats, asyncpg) not packaged here
  doCheck = false;

  pythonImportsCheck = [ "abxbus" ];

  meta = {
    changelog = "https://github.com/ArchiveBox/abxbus/releases";
    description = "Pydantic-powered event bus for the ArchiveBox plugin ecosystem";
    homepage = "https://github.com/ArchiveBox/abxbus";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ philocalyst ];
  };
})
