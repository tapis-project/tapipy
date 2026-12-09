{
  description = "TapisUI DevEnv";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
        # Match the python:3.12 base images. uv uses this interpreter (UV_PYTHON below);
        # deps come from uv.lock into .venv, not from nixpkgs.
        python = pkgs.python312;
        commonPackages = [
          python
          pkgs.uv
          pkgs.docker
          pkgs.gnugrep
          pkgs.xdg-utils
          pkgs.which
          pkgs.ripgrep
          pkgs.fd
          pkgs.libffi # needed for cffi package which is a dependency of something
        ];

        # menu script package with an optional version parameter
        tapisMenu = pkgs.writeScriptBin "menu" ''
          #!${pkgs.bash}/bin/bash
          echo -e "Entering tapipy nix development environment..."

          # if input $1 is version or --version, show npm and node version
          if [[ "$1" == "version" || "$1" == "--version" ]]; then
            PYTHON_VERSION=$(python --version)
            UV_VERSION=$(uv --version)
            NIX_VERSION=$(nix --version)
            echo -e "Python: $PYTHON_VERSION"
            echo -e "uv: $UV_VERSION"
            echo -e "Nix: $NIX_VERSION"
          fi

          if ! docker info > /dev/null 2>&1; then
            echo "Docker: Not running. Please start Docker on host. Some commands may not work."
          else
            echo "Docker: $(docker -v)"
          fi


          echo -e "\nAvailable Makefile commands:
          ============================
            - make build: Build the Python package
            - make install: Install the Python package
            - make test: Run tests (in Docker) (must place password in Makefile)
            - make pull_specs: Update OpenAPI specs
          
          Available uv commands:
          ============================
            - uv sync: Create/refresh .venv from uv.lock (incl. dev group)
            - uv lock: Re-resolve uv.lock after editing pyproject.toml
            - uv lock --upgrade: Bump all deps within pyproject ranges
            - uv run <cmd>: Run command in .venv
            - uv build: Build sdist + wheel into dist/
            - make publish-test / make publish: Upload to TestPyPI / PyPI
          
          Common commands:
          ============================
            - menu: callable from nix shell, shows this help message
            - menu --version: shows npm and node version + menu
            - nix develop -i: --ignore-environment to isolate nix shell from user env
            - nix develop .#menu: runs menu version in nix shell
            - nix flake show: to view flake outputs

          To Run Tapipy in Dev Shell:
          ============================
            1. Enter shell with: nix develop
            2. Install tapipy from source with: uv sync
            3. Enter python repl: uv run python
          "
        '';
      in {
        devShells = {
          default = pkgs.mkShell {
            packages = commonPackages ++ [
              tapisMenu
            ];
            env = {
              UV_PYTHON = "${python}/bin/python3";
              UV_PYTHON_DOWNLOADS = "never";
            };
            shellHook = ''
              menu version
            '';
          help = pkgs.mkShell {
            packages = commonPackages;
            shellHook = ''
              echo "Entering TapisUI nix shell..."
              echo "Available make commands:"
              echo "========================="
              make help
            '';
            };
          };
        };
      }
    );
}

