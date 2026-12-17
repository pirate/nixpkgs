{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
}:

buildNpmPackage rec {
  pname = "readability-extractor";
  version = "0.0.16";

  src = fetchFromGitHub {
    owner = "ArchiveBox";
    repo = "readability-extractor";
    tag = "v${version}";
    hash = "sha256-lWEm2awQOEibPPBP8lHWzV9rTD2zBtqRpULumjfCyqE=";
  };

  dontNpmBuild = true;

  npmDepsHash = "sha256-keKrgJnyo7j86GMJJa1kyjP63tdQo+OWsqKjgRcGgzE=";

  meta = {
    homepage = "https://github.com/ArchiveBox/readability-extractor";
    description = "JavaScript wrapper around Mozilla Readability for ArchiveBox to call as a oneshot CLI to extract article text";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ viraptor ];
    mainProgram = "readability-extractor";
  };
}
