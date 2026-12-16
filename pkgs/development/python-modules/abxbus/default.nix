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
  version = "2.5.74";
  pyproject = true;

  src = fetchPypi {
    inherit (finalAttrs) pname version;
    hash = "sha256-0+nmCXBN2v3xuTXuAlR4lWvFzV8ZJTx4huDFYctgusM=";
  };

  postPatch = ''
    # ArchiveBox 0.9.73 still pins abxbus from before its uv_build 0.13 support.
    substituteInPlace pyproject.toml \
      --replace-fail 'uv_build>=0.11.11,<0.12.0' 'uv_build>=0.11.11,<0.14.0'
  '';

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
