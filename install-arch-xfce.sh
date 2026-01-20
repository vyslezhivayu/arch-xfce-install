#!/bin/bash
set -e

### 1. Enable NTP
timedatectl set-ntp true

### 2. Mount partitions (CHANGE IF NEEDED)
mount /dev/nvme0n1p2 /mnt
mkdir -p /mnt/boot
mount /dev/nvme0n1p1 /mnt/boot

### 3. Base system
pacstrap /mnt base linux linux-firmware linux-headers nano grub efibootmgr networkmanager

### 4. fstab
genfstab -U /mnt >> /mnt/etc/fstab

### 5. Chroot
arch-chroot /mnt /bin/bash <<EOF

### Locale, time, hostname
sed -i 's/#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen
locale-gen
echo LANG=en_US.UTF-8 > /etc/locale.conf
ln -sf /usr/share/zoneinfo/Europe/Berlin /etc/localtime
hwclock --systohc
echo arch > /etc/hostname

### Intel drivers
pacman -S --noconfirm mesa mesa-vulkan-drivers vulkan-intel intel-media-driver libva-intel-driver

### PipeWire
pacman -S --noconfirm pipewire pipewire-alsa pipewire-pulse pipewire-jack wireplumber

### XFCE + LightDM
pacman -S --noconfirm xfce4 xfce4-goodies lightdm lightdm-gtk-greeter lightdm-gtk-greeter-settings

### Themes & icons (classic XFCE 4.4 look)
pacman -S --noconfirm gtk2-engines gtk-engine-murrine gnome-icon-theme tango-icon-theme

### Utilities
pacman -S --noconfirm gvfs thunar thunar-volman xfce4-terminal xfce4-appfinder usbutils pciutils ntfs-3g e2fsprogs dosfstools

### MPlayer
pacman -S --noconfirm mplayer ffmpeg libdvdcss

### Enable services
systemctl enable NetworkManager
systemctl enable lightdm

### Bootloader
grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=Arch
grub-mkconfig -o /boot/grub/grub.cfg

### User
useradd -m -G wheel user
echo "user:1234" | chpasswd
echo "root:1234" | chpasswd
sed -i 's/# %wheel ALL=(ALL) ALL/%wheel ALL=(ALL) ALL/' /etc/sudoers

### XFCE CONFIG
mkdir -p /home/user/.config/xfce4/xfconf/xfce-perchannel-xml

cat > /home/user/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml <<CFG
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general">
    <property name="theme" type="string" value="Clearlooks"/>
    <property name="use_compositing" type="bool" value="false"/>
  </property>
</channel>
CFG

cat > /home/user/.config/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml <<CFG
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xsettings" version="1.0">
  <property name="Net/ThemeName" type="string" value="Clearlooks"/>
  <property name="Net/IconThemeName" type="string" value="Tango"/>
</channel>
CFG

mkdir -p /home/user/.config/xfce4/panel
cp -r /etc/xdg/xfce4/panel/default.xml /home/user/.config/xfce4/panel/

chown -R user:user /home/user/.config

EOF

echo "=== INSTALLATION COMPLETE ==="
