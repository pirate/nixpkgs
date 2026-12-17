{
  lib,
  python3Packages,
  versionCheckHook,
}:
python3Packages.buildPythonApplication (finalAttrs: {
  pname = "forum-dl";
  version = "0.3.0";
  pyproject = true;

  src = python3Packages.fetchPypi {
    pname = "forum_dl";
    inherit (finalAttrs) version;
    hash = "sha256-YmnIerB7SU+4iHI0ofWEYag3a5DLJ9NRI6Mdg2/kAjc=";
  };

  build-system = [ python3Packages.setuptools ];

  # The abandoned cchardet distribution has no builds for current Python.
  # Its maintained fork supplies the same module for BeautifulSoup.
  pythonRemoveDeps = [ "cchardet" ];
  dependencies = with python3Packages; [
    beautifulsoup4
    faust-cchardet
    html2text
    lxml
    pydantic
    python-dateutil
    requests
    tenacity
    urllib3
    warcio
  ];

  # Nix Python launchers initialize site-packages after sitecustomize.
  # Use Pydantic 2's serializer directly to retain subclass fields.
  postPatch = ''
    substituteInPlace forum_dl/writers/jsonl.py \
      --replace-fail 'entry.json(models_as_dict=False)' 'entry.model_dump_json(serialize_as_any=True)'
  '';

  pythonImportsCheck = [ "forum_dl" ];
  nativeInstallCheckInputs = [ versionCheckHook ];
  versionCheckProgramArg = "--version";

  meta = {
    description = "Download posts and threads from forums, news aggregators and mail archives";
    homepage = "https://github.com/mikwielgus/forum-dl";
    license = lib.licenses.mit;
    mainProgram = "forum-dl";
  };
})
