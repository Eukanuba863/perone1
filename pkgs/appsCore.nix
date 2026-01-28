{ config, pkgs, lib, ... }:

{
  imports = [];

  # Core application packages
  environment.systemPackages = with pkgs; [
    age
    appimage-run #this allows boot.binfmt section to be run directly on appimage files
    bc
    brave
    btrfs-progs
    cifs-utils
    coreutils
    cryptsetup
    curl
    dconf
    dig
    ffmpeg
    file
    file-roller
    galculator
    gdk-pixbuf
    gnupg
    pinentry-curses
    gparted
    hwloc
    imagemagick
    inxi
    libavif
    libwebp
    lshw
    meld
    nmap
    ntfsprogs
    onlyoffice-desktopeditors
    openssh
    pciutils
    pdfarranger
    putty
    python3
    qpdfview
    qview
    #rpi-imager
    sane-airscan
    sane-backends
    signal-desktop
    simple-scan
    smartmontools
    sops
    thunderbird
    tigervnc
    unzip
    usbutils
    vim
    virtiofsd
    vlc
    webp-pixbuf-loader
    wget
    wineWowPackages.stable
    yt-dlp
    zenity
    zip
  ];
} 