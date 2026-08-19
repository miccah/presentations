{
  description = "prez";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  };

  outputs = { self, nixpkgs }:
  let
    system = "x86_64-linux";
    pkgs = import nixpkgs {
      inherit system;
    };
    fontsConf = pkgs.makeFontsConf {
      fontDirectories = [
        pkgs.jetbrains-mono
        pkgs.dejavu_fonts
      ];
    };
  in {
    devShells.${system}.default = pkgs.mkShell {
      packages = with pkgs; [
        # Add packages here.
        marp-cli  # markdown presentation tool
        firefox   # for rendering
      ];
      shellHook = ''
        export FONTCONFIG_FILE="${fontsConf}"
      '';
    };
  };
}
