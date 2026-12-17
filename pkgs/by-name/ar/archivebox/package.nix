{
  lib,
  stdenv,
  python3,
  fetchFromGitHub,
  callPackage,
  wget,
  git,
  ripgrep,
  sonic-server,
  liteparse,
  tesseract,
  imagemagick,
  jq,
  file,
  libjxl,
  chromium,
  yt-dlp,
  nodejs,
  pnpm_10,
  gnused,
  uv,
  ffmpeg-headless,
  poppler-utils,
  gallery-dl,
  defuddle,
  readability-extractor,
  abxbus-js,
  mercury-parser,
  papers-dl,
  podcast-archiver,
  sharepoint-to-text,
  playwright-driver,
  opentimestamps-client,
  opendataloader-pdf,
  jre,
  unzip,
  versionCheckHook,
  nix-update-script,
  # Extra Python packages to add to the archivebox environment (e.g., abx-compatible plugins)
  extraPackages ? (_ps: [ ]),
}:

let
  opencode = callPackage ./opencode.nix { };
  forum-dl = callPackage ./forum-dl.nix { python3Packages = python.pkgs; };
  withOpenCode = lib.meta.availableOn stdenv.hostPlatform opencode;
  python = python3.override {
    self = python;
    packageOverrides = callPackage ./python-packages.nix { };
  };
  pythonDependencies =
    with python.pkgs;
    [
      ### Django libraries
      archiveboxSetuptools
      django
      uvicorn
      daphne
      autobahn
      twisted
      django-ninja
      django-extensions
      django-signal-webhooks
      django-admin-data-views
      django-object-actions
      bleach

      ### CLI / Logging
      click
      rich
      rich-click
      # abx-dl excludes psutil 7.2.2. Keep IPython on the same version without
      # rebuilding mypy and its dependents across the entire Python package set.
      (ipython.override { psutil = abx-plugins.psutil; })

      ### Host OS / System
      supervisor
      abx-plugins.psutil
      platformdirs
      py-machineid
      atomicwrites
      browser-cookie3
      psycopg
      toml

      ### Base types
      pydantic
      pydantic-settings
      base32-crockford
      uuid7

      ### Static typing
      django-stubs

      ### API clients
      requests
      sonic-client

      ### Parsers
      pillow
      feedparser
      markdown
      regex
      tldextract
      dateparser
      croniter
      tzdata
      w3lib

      ### Binary / Package management
      abxbus
      abxpkg
      abx-plugins
      abx-dl
    ]
    ++ python.pkgs.uvicorn.optional-dependencies.standard
    ++ lib.flatten (lib.attrValues python.pkgs.abx-plugins.optional-dependencies)
    ++ (extraPackages python.pkgs);
in

python.pkgs.buildPythonApplication (finalAttrs: {
  pname = "archivebox";
  version = "0.9.80rc197";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "ArchiveBox";
    repo = "ArchiveBox";
    rev = "d60dc67124ed8912239aa2e5c2da278c517b2ec5";
    hash = "sha256-iW4bdQbWDsD6FczZt7dMurmudE/lqkKGIabP66P5Uf8=";
  };

  build-system = with python.pkgs; [
    pdm-backend
  ];

  # Dependencies are ordered the same way that upstream does in their pyproject.toml
  # so that it is easier to tell if dependencies are added/removed on upgrade
  dependencies = pythonDependencies;

  optional-dependencies = {
    ldap = with python.pkgs; [
      python-ldap
      django-auth-ldap
    ];
    debug = with python.pkgs; [
      django-debug-toolbar
      djdt-flamegraph
      ipdb
      requests-tracker
      django-autotyping
    ];
  };

  nativeInstallCheckInputs = [
    versionCheckHook
  ];

  # Use normal executable discovery. ArchiveBox honors user-specified
  # *_BINARY paths and installs missing Python and JavaScript helpers itself.
  makeWrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    "${lib.makeBinPath (
      [
        python.pkgs.supervisor
        sonic-server
        git
        wget
        unzip
        ripgrep
        nodejs
        # Match abxpkg’s pnpm major for optional browser dependencies.
        pnpm_10
        gnused
        uv
        yt-dlp
        ffmpeg-headless
        poppler-utils
        gallery-dl
        defuddle
        readability-extractor
        forum-dl
        mercury-parser
        papers-dl
        podcast-archiver
        sharepoint-to-text
        python3.pkgs.trafilatura
        opentimestamps-client
      ]
      ++ lib.optionals (lib.meta.availableOn stdenv.hostPlatform opendataloader-pdf) [
        opendataloader-pdf
        jre
      ]
      ++ lib.optionals (lib.meta.availableOn stdenv.hostPlatform liteparse) [
        liteparse
        tesseract
        imagemagick
        libjxl
      ]
      ++ lib.optionals withOpenCode [
        opencode
        jq
        file
      ]
      ++ lib.optional (lib.meta.availableOn stdenv.hostPlatform chromium) chromium
    )}"
    "--prefix"
    "NODE_PATH"
    ":"
    (lib.makeSearchPath "lib/node_modules" [
      abxbus-js
      playwright-driver.playwright
    ])
    "--set-default"
    "ARCHIVEBOX_COMMIT_HASH"
    finalAttrs.src.rev
    "--set-default"
    "UV_PYTHON_DOWNLOADS"
    "never"
  ]
  ++ lib.optionals (!lib.meta.availableOn stdenv.hostPlatform chromium) [
    "--set-default"
    "CHROME_ENABLED"
    "False"
  ];

  passthru = {
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Open source self-hosted web archiving";
    longDescription = ''
      ArchiveBox is a powerful, self-hosted internet archiving solution to collect, save,
      and view websites offline. It supports multiple output formats (WARC, HTML, PDF,
      screenshot, and more) and can be extended with plugins via the abx-plugins ecosystem.
    '';
    homepage = "https://archivebox.io";
    changelog = "https://github.com/ArchiveBox/ArchiveBox/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ philocalyst ];
    platforms = lib.platforms.unix;
    mainProgram = "archivebox";
  };
})
