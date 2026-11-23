{ pkgs }:

let
  unstable = import <unstable> { };

  # qemu 6
  qemu_pkgs = import (builtins.fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/d1c3fea7ecbed758168787fe4e4a3157e52bc808.tar.gz";
  }) { };

  # qemu 2.12
  # qemu_pkgs = import (builtins.fetchTarball {
  #       url = "https://github.com/NixOS/nixpkgs/archive/676f09be679e3d4d8758356914ef4ae81388bcc5.tar.gz";
  #   }) {};

  qemu6 = qemu_pkgs.qemu;

in
with pkgs;
[
  vim
  gnumake
  yarn
  nodejs
  bun
  starship
  atuin
  eza # more powerful ls
  git
  tig
  include-what-you-use
  libclang # 各种 clang 基本工具，例如 clang-doc
  libllvm
  lld
  # gnuplot
  ccache
  opam
  moreutils # jq 无法本地修改，提供 sponge
  (if stdenv.isDarwin then yazi else unstable.yazi)
  # mold
  spin
  swarm # 形式化验证工具
  bat
  go
  # ruby
  # procdump 微软的 ProcDump 的 linux 移植
  ouch # 简化压缩/解压缩的使用
  # xpipe # 管理服务器的工具
  # gitea # 好吧，还需要手动搭建数据库才可以
  sipcalc # ip 计算
  rsync
  novnc
  # postman # 不会用，API 工具
  # grpcurl # rpc 相关
  # uutils-coreutils # @todo 到时候尝试下 rust 的 coreutils
  lua
  # zfs
  # 文件浏览器
  # xplr

  # pass # wireguard 作者维护的密码管理工具
  # TODO virt-customize -a bionic-server-cloudimg-amd64.img --root-password password:<pass>
  # libguestfs
  # libguestfs-appliance
  # cloud-utils
  # adoptopenjdk-icedtea-web # 用于打开 impi jnlp 文件
  # minicom
  # typos # 检查代码中 typo ，不过 LLM 似乎做的更好?
  cmake
  # ov # feature rich pager
  # zig
  zstd
  termshark
  dnsmasq
  # audit # 没啥意义，用不起来
  # tmux 3.2 crashed in grid_reflow_join while mouse-resizing panes.
  tmux
  tmuxp
  pueue
  screen
  gitui
  jq
  # yq-go
  htop
  # glances # 又一个 htop
  btop
  unzip
  fzf
  ripgrep
  # TODO 似乎这个 binutils 真的是多余的，但是为什么只有到 mac 上才发现
  # binutils
  lsof
]
++ pkgs.lib.optionals (stdenv.isLinux) [
  gcc
  valgrind
  nerdctl
  nbd
  procps
  pciutils
  # ceph
  # 真的奇怪，ceph 和 bcc 居然用冲突
  bcc
  nvme-cli
  nvmet-cli

  # kmon # 方便的管理内核模块
  numactl
  # numatop # CPU 根本不支持
  # kexec-tools # nixos 中没法用
  rpm

  ethtool
  # conntrack-tools # 分析 conntrack 表
  # dhcpcd # 这个东西和 nixos 不兼容
  nethogs
  netcat # 提供 nc 命令
  # systeroid
  xclip # x clipboard
  # wl-clipboard # wayland clipboard
  aspell
  aspellDicts.en

  dracut
  # ventoy # 被 ban 掉了
  gdb
  iw # wifi 管理

  # busybox # 提供 devmem 等工具，但是会覆盖很多工具，不要打开
  # debootstrap # 制作 rootfs 的工具
  # fakeroot

  libgcc # gcov

  drm_info
  ipmitool
  hdparm
  smartmontools # 监视硬盘健康
  lshw # 侧重于展示 bus 的结构
  hwloc # 侧重于展示 cache
  hw-probe # sudo -E hw-probe -all -upload
  perf
  linuxKernel.packages.linux_6_18.cpupower
  linuxKernel.packages.linux_6_18.mm-tools
  gperftools # 主要提供 pprof 功能，但是没用过
  # TODO 怎么将内核和 nixpkgs/sys/kernel-options.nix ，而且 kernel.dev 做啥用的
  # linuxPackages_6_10.kernel.dev
  coccinelle

  # 没法用，还需要内核模块
  # error opening device /dev/scap0. Make sure you have root credentials and that the scap module is loaded: No such file or directory
  # linuxPackages_6_10.sysdig

  # cflow # 感觉很弱，没用懂
  strace

  pahole
  xdp-tools
  bpftrace
  blktrace
  bpftools
  bpftune
  pwru # ebpf 抓包工具
  # kernelshark
  trace-cmd
  lttng-tools
  babeltrace2
  # hotspot
  # heaptrack

  # 固件相关
  acpi
  acpitool
  acpica-tools
  dmidecode # sudo dmidecode -t 1

  libiscsi
  openiscsi
  lsscsi
  # sg3_utils # 提供 scsi_logging_level
  # targetcli-fb

  podman # 无需 systemd ，home-manger 就可以安装
  # podman-tui
  # minio
  # kubeadm
  # slirp4netns
  # runc
  # crun
  # youki
  # kind
  # 需要的话，打开这几个看看
  # k9s
  # kubectl
  # kubernetes-helm
  # minikube

  # openvswitch-lts # 通过 nixpkgs/sys/cli.nix 安装
  bridge-utils

  qemu
  # qemu6
  # lima # 虚拟机工具
  # libvirt # 提供 virsh
  # virt-manager # qemu 的图形管理
  # quickemu
  # krunvm # 有待尝试
  # nixos-shell # 效果一般，不够灵活

  # buildah
  virtiofsd
  # nixpacks

  # 想不到 ltrace macos 不支持
  ltrace # library trace

  sysbench

  sysstat # sar, iostat and pidstat mpstat
  atop # 类似 htop ，但是展示的内容不同
  # nmon # 又一个 monitor

  psmisc # 包含 pstree fuser 等工具

  usbutils
  cyme # 一个更加好看的 usbutils

  # lm_sensors # 获取 CPU 温度，但是 btop 差不多可以了

  # @todo 使用 sudo mkfs.xfs -f /dev/sda1 还是需要 nix-shell -p libxfs
  # nixos 有这个问题，如果只是安装 home-manger 没有这个问题
  libxfs
  # bcachefs-tools
  quota
  libcgroup
  cpulimit


  # iptraf-ng # 网络流量分析
  # ifmetric
]
++ [
  # oh-my-posh # @todo for powershell
  # gource
  fastfetch
  bear
  tree
  fd
  file
  # 磁盘管理工具
  # parted
  duf # 更好的 df -h
  zoxide # better jump
  # ncdu # 更加易用的 du
  gdu
  # du-dust # 方便找大文件
  socat # unix domain
  delta # git diff
  icdiff
  # git-filter-repo # 批量修改历史
  # act # Run github action locally
  # git-secrets
  # bandwidth 已经不维护了
  # openfortivpn # 可以用的
  # sniffnet # 一个直接简单易用的
  nmap
  iftop
  # neomutt # 邮件列表，很难用
  b4
  # weechat
  # offlineimap # 下载邮件的工具，很难用
  tcpdump
  # tcptrace 已经从 nixpkgs 26.05 中移除（broken + upstream gone）
  proxychains-ng
  sshpass
  gping # better ping
  fping # 更高性能的 ping
  # frp # 反向代理
  stress-ng
  # OVMFFull # 存储在 /run/libvirt/nix-ovmf/ 下
  hexyl # 分析二进制
  hevi # 
  # hyperfine # 命令行性能测试工具
  # rasdaemon # @todo 莫名其妙，不知道怎么使用
  ninja

  nix-tree # 动态的展示每一个包的依赖
  # nix-index
  nixd # nix 语言的 lsp
  nixfmt
  # debootstrap # 制作 uml 的工具
  meson
  neovim
  # translate-shell # TODO 需要下联网问题
  luarocks
  # zed-editor # 默认不支持中文，放弃
  # helix # modern neovim
  # cheat
  # wakatime
  shellcheck
  shfmt
  tree-sitter
  iperf
  # linuxPackages_latest.systemtap # 似乎这个让 libvirt 的编译开始依赖 systemdtab 的头文件了
  # 其实也不能用
  # ERROR: kernel release isn't found in "/nix/store/n3nrix9pc0m1ywzg8dq71bh2xr82c7l5-linux-6.3.5-dev"
  # 还是在虚拟机勉强维持生活吧
]
++ pkgs.lib.optionals (builtins.currentSystem == "x86_64-linux") [
  auto-cpufreq
  cpuid
  pcm
  # zenith-nvidia # 用处不大，和 top 功能重叠
  # nvitop # 美观，比 nvidia-smi 好用
  oxtools # 提供 vmtop ，这个工具 arm 没有我是没想到的
  powertop # 分析功耗
  # intentrace # strace 类似工具，2026-01-20 已经不更新了
  i7z # 观察 cstate
  linuxKernel.packages.linux_6_18.turbostat # arm 环境没有
]
++ [
  # @todo https://github.com/kkharji/sqlite.lua/issues/28
  # 需要设置 libsqlite3.so 的位置
  sqlite
  # wirelesstools
  dos2unix
  # @todo 传统调试工具专门整理为一个包
  # dpdk
  # firecracker
  inetutils
  (python3.withPackages (
    p: with p; [
      ipython
      gcovr
      pygments # 让 gdb-dashboard 支持高亮
      pytest
    ]
  ))
  uv # 似乎现在大家更加推荐使用这个作为 python 的包管理器
  ruff # python linter/formatter，替代 black/autopep8
  # perl
  # man-db
  # man-pages
  man-pages-posix
  pre-commit
  lazydocker
  # docker-compose
  openssl
  minicom
  # arp-scan
  # nixos-generators # 基于当前系统生成 qcow2
  # packer # 制作 qcow2 镜像
  gum
  # asciidoc # 忘记做啥的了
  fio
  genact # A nonsense activity generator
  # wtf # The personal information dashboard for your terminal
  progress # 展示 cp dd 之类的进度条
  viddy # A modern watch command.
  # mcfly # better ctrl-r for shell
  # bat # better cat
  # procs # better ps ，但是 ps 才是 yyds
  tokei # 代码统计工具，比 cloc 性能好
  zellij # tmux 替代品
  # kvmtool
  # just # 在对应的目录中自定义执行命令
  # (import (fetchTarball https://install.devenv.sh/latest)).default # 浪费人生宝贵的 2h ，不明觉厉
  # devenv # 需要配置 nix cache ，感觉完全不靠谱啊
  # @todo 不知道为什么，这种方法不行
  # (import (fetchTarball https://github.com/blitz/x86-manpages-nix/archive/master.tar.gz))
  swtpm # windows 11 启动需要
  # nushell
  # powershell
  # vector
  git-review

  # containerd # @todo 测试下，按道理 containerd 不是一个服务吗?

  calcure # 日历，@todo 可以定制化的，有趣

  # openjdk
  # dockerTools @todo # 使用 nixos 构建 docker
  # https://nixos.org/manual/nixpkgs/stable/#sec-pkgs-dockerTools
  bc # bash 数值计算
  # bash_unit

  cowsay
  asciiquarium # 海底世界
  figlet # 艺术字
  lolcat # 彩虹 cat
  nyancat # 彩虹猫咪

  # dig # dns 分析

  # butane # fedora coreos 的安装工具
  # httpie # http baidu.com
  lcov

  # czkawka # 垃圾文件清理

  # cachix # nixos 的高级玩法，自己架设 binary cache
  clash-meta

  # lsp && formatter
  cargo
  # 似乎不需要在这里安装 rust 的工具
  # rust-analyzer
  # rustfmt
  # clippy

  typst
  cppman
  ccls
  checkmake
  stylua
  nasm
  deno # 用于 markdown 格式化
  # opencode # 还是用 curl 了安装了，这个迭代的太快了

  # efm-langserver # 集成 shellcheck
  # lua-language-server
  # marksman # nixos 不可以通过 mason 来安装，有动态库的问题
  # typos-lsp
  # pyright
  gh
]

++ pkgs.lib.optionals (stdenv.isDarwin) (with pkgs; [
  git-lfs
  curl
  wget
  zip
  gnupg
  openssh
  pkg-config
  clang
  efm-langserver 
  lua-language-server
  nerd-fonts.fira-code
  rustc
])
