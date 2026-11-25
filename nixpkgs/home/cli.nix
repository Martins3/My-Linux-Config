{
  config,
  pkgs,
  lib,
  ...
}:

let
in
{
  home.stateVersion = "23.11";
  home.username = builtins.getEnv "USER";
  home.homeDirectory = builtins.getEnv "HOME";
  # 2026-11-25
  # 解决，SSH 直接执行命令时，zsh 不读取登录 shell 的 PATH 配置 的问题件
  # 我不太确认这个问题是不是该如此解决
  home.sessionPath = [ "${config.home.profileDirectory}/bin" ];


  home.packages = import ./tools.nix { inherit pkgs; };

  programs.fish = {
    enable = false;
  };

  programs.zsh = {
    enable = true;
    dotDir = config.home.homeDirectory;
    shellAliases = { };
    initContent = "
    source ${config.home.homeDirectory}/.dotfiles/config/zsh
    ";

    plugins = [
      {
        name = "zsh-autosuggestions";
        file = "zsh-autosuggestions.zsh";
        src = "${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions";
      }
    ];

    oh-my-zsh = {
      enable = true;
      plugins = [ "git" ];
      theme = "robbyrussell";
    };
  };

  home.file.gitconfig = {
    source = ../../config/gitconfig;
    target = ".gitconfig";
  };

  home.file.gdbinit = lib.mkIf pkgs.stdenv.isLinux {
    source = pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/cyrus-and/gdb-dashboard/7b9b1260a8b3e9dd57b6cbf302bdfba71cec4014/.gdbinit";
      hash = "sha256-U83w4tm6FJRtLbeBb+GH/JP9DY+uhWyPUQv19cY5XpI=";
      name = "gdbinit";
    };
    target = ".gdbinit";
  };

  home.file.gdb_dashboard_init = lib.mkIf pkgs.stdenv.isLinux {
    source = ../../config/gdbinit;
    target = ".gdbinit.d/init";
  };

  home.file.gdb_fzf = {
    source = ../../config/gdb-fzf.py;
    target = ".gdbinit.d/gdb-fzf.py";
  };

  home.file.npm = {
    source = ../../config/npmrc;
    target = ".npmrc";
  };

  xdg.configFile."nix/nix.conf" = lib.mkIf pkgs.stdenv.isDarwin {
    text = "experimental-features = nix-command flakes\n";
  };

  fonts.fontconfig.enable = pkgs.stdenv.isLinux;

  programs.direnv.enable = true;
  programs.direnv.nix-direnv.enable = true;
}
