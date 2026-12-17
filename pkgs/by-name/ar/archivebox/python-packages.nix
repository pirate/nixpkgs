# Scope these dependency updates to ArchiveBox while nixpkgs is behind its
# minimum versions. Keep the Python package metadata and runtime checks intact.
{
  fetchPypi,
  fetchFromGitHub,
  rustPlatform,
  python3Packages,
  openssh,
}:
self: super:
let
  pydanticSource = fetchFromGitHub {
    owner = "pydantic";
    repo = "pydantic";
    tag = "v2.14.4";
    hash = "sha256-RZ70cbRbA+fNAgzZdEQbklTICmvvtz0oD53ZqUCQPzg=";
  };
in
{
  pydantic-core = super.pydantic-core.overridePythonAttrs {
    version = "2.50.5";
    src = pydanticSource;
    cargoDeps = rustPlatform.fetchCargoVendor {
      pname = "pydantic-core";
      version = "2.50.5";
      src = pydanticSource;
      sourceRoot = "source/pydantic-core";
      hash = "sha256-D1oZbsjTEh6f4Quo9bBEz5WtB4L+zeQPxxqDkC8w5Vc=";
    };
  };
  # Pydantic is only a test dependency of these build tools. Keep their
  # existing versions so changing Pydantic does not rebuild Django.
  inherit (python3Packages) syrupy yarl versioningit;
  pydantic = super.pydantic.overridePythonAttrs (old: {
    version = "2.14.4";
    src = pydanticSource;
    # The pytest 9.1 fix is in this release.
    patches = [ ];
    nativeCheckInputs = old.nativeCheckInputs ++ [ python3Packages.pytest-examples ];
    # The strict xfail passes on both Nix builds. Require the actual GC
    # assertions to pass instead of treating that success as an error.
    postPatch = old.postPatch + ''
      sed -i '/^@pytest.mark.xfail($/,/^)/d' tests/pydantic_core/test_garbage_collection.py
    '';
  });
  django = python3Packages.django_6;
  # Use newer setuptools at runtime only. Replacing the build backend for
  # every Python package would invalidate the entire interpreter's cache.
  archiveboxSetuptools = super.setuptools.overridePythonAttrs {
    version = "84.2.1";
    # This release already ships a static version in pyproject.toml.
    patches = [ ];
    postPatch = "";
    src = fetchFromGitHub {
      owner = "pypa";
      repo = "setuptools";
      tag = "v84.2.1";
      hash = "sha256-obgIUthGkB2A3DrxtiQDh2wf2BStaDtPdqOPIX52P+c=";
    };
  };
  uvicorn = super.uvicorn.overridePythonAttrs {
    version = "0.54.0";
    src = fetchPypi {
      pname = "uvicorn";
      version = "0.54.0";
      hash = "sha256-ouM8v6oDBvjmsME+DLidfXoto+YrkMZuGMM9mAeyhiA=";
    };
  };
  autobahn = super.autobahn.overridePythonAttrs (old: {
    version = "26.10.1";
    src = fetchPypi {
      pname = "autobahn";
      version = "26.10.1";
      hash = "sha256-CswAiV1NOwa1XkyUVZLUJgMwYsmJyikQdJd3qFX6ono=";
    };
    dependencies =
      old.dependencies
      ++ (with self; [
        cbor2
        cffi
        msgpack
        ujson
      ]);
    nativeCheckInputs = old.nativeCheckInputs ++ [ self.twisted ];
    # The optional mnemonic helper imports python-ecdsa, which is marked
    # insecure in nixpkgs. Keep it out of ordinary WebSocket imports.
    postPatch = ''
      sed -i -e '/^from autobahn.wamp.mnemonic import mnemonic_to_private_key$/d' \
        -e '/^            key_raw = mnemonic_to_private_key/i\            from autobahn.wamp.mnemonic import mnemonic_to_private_key' \
        src/autobahn/wamp/cryptosign.py
    '';
  });
  twisted = super.twisted.overridePythonAttrs (old: {
    version = "26.10.0";
    nativeCheckInputs = old.nativeCheckInputs ++ [ openssh ];
    src = fetchFromGitHub {
      owner = "twisted";
      repo = "twisted";
      tag = "twisted-26.10.0";
      hash = "sha256-o+wTcaUDByZFs63fu4/h5HLt1LFXGjBgh1yK+B/9VPM=";
    };
    # This release includes the pyOpenSSL X509Req migration.
    patches = [ ];
  });
  # Only the proxy test (already excluded by nixpkgs) imports wsgiprox.
  warcio = super.warcio.overridePythonAttrs {
    # The nixpkgs offline test patch creates its own conftest. Keep both
    # sets of fixtures now that warcio includes one of its own.
    prePatch = "mv test/conftest.py upstream.py";
    postPatch = "cat upstream.py >> test/conftest.py";
    nativeCheckInputs = with self; [
      httpbin
      multidict
      pytestCheckHook
      requests
      pytest-cov-stub
    ];
    version = "1.8.2";
    src = fetchFromGitHub {
      owner = "webrecorder";
      repo = "warcio";
      tag = "v1.8.2";
      hash = "sha256-UZO8Rt0Y3oLBlgCFKppvYczTQMh09VVYlSQ1TTuU5ec=";
    };
    propagatedBuildInputs = [ self.six ];
    build-system = [ self.setuptools ];
  };
}
