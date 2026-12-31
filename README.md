# Abyssal-Linux</br>
<img width="256" height="256" alt="abyssal" src="https://raw.githubusercontent.com/MikaSukie/Abyssal-Linux/refs/heads/main/iso-profiles/AbyssalLinux/root-overlay/usr/share/icons/hicolor/scalable/abyssal.svg" />

The official repository for Abyssal Linux.</br>

> [!TIP]
> Login Credentials for the LIVE ISO are as follows:</br>
  username: "abyssal"</br>
  password: "abyssal"</br>

# Installation:</br>
 - 1 Download the latest ISO from the releases tab</br>
 - 2 flash it into a INSTALLATION MEDIUM (disk) or copy the iso onto a MEDIUM (disk) with ventoy installed.</br>
 - 3 Plug in the INSTALLATION MEDIA (disk) into the PC that will have the OS installed</br>
 - 4 Open your boot menu, select the INSTALLATION MEDIA (disk) and boot into it (MAKE SURE IT IS BOOTING IN UEFI MODE!)</br>
 - 5 Select your timezone in the GRUB bootloader</br>
 - 6 Then boot into the ISO (First option to boot into a CD/DVD/ISO)</br>
 - 7 Let it boot</br>

 - 9 Run "sudo abyxstall" (This will be the installer)</br>
 - 10 Connecting you to a network will be on this step (the first step)</br>
> [!CAUTION]
> THIS WILL WIPE YOUR DRIVE! (Cause you to lose data on the selected drive!)
 - 11 In partitioning, if you want to wipe a parent drive, select "w", if you formatted a disk yourself and want to use those existing partitions, select "e"</br>

> [!TIP]
> When typing disk names you may write them in the format /dev/DEVICE or just DEVICENAME "/dev/" is optional.</br>

> [!IMPORTANT]
> UNLESS YOU HAVE A SEPARATE PARTITION FOR '/home/' you may leave the home partition selector empty/none.</br>

 - 12 After answering if you want pipewire, the installer is automated from here (INCLUDING NVIDIA Driver installation + pacman hook.)</br>
> [!WARNING]
> MAY ASK YOU WHETHER THE HOST IS A LAPTOP OR NOT (Driver differences!)

 - 13 In the Hostname Selector type your hostname, may contain a-z and "-" (dashes)</br>
 - 14 For the timezone selector, chose your closest or matching one through this list:</br>
   <a>https://github.com/MikaSukie/Abyssal-Linux/blob/main/linux-iana-timezones.md<a></br>
 - 15 Locale setup, select your locales from the list of valid locales<br>
   <a>https://github.com/MikaSukie/Abyssal-Linux/raw/refs/heads/main/linux-locales.md<a>
 - 16 Configure the Root password</br>
 - 17 Configure the Users and their passwords</br>
 - 18 The Bootloader will be automatically installed and configured</br>

 > [!IMPORTANT]
 > REMEMBER to connect to a network after boot using nmcli!
 - 19 You should be able to reboot into the new (base) system</br>
