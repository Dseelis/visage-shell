package main

import (
	"bufio"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"strings"
)

type component struct {
	id, title string
	packages  []string
}

var components = []component{
	{"desktop", "Desktop integration: audio, Wi-Fi, clipboard, fonts and locking", []string{
		"pipewire", "wireplumber", "networkmanager", "wl-clipboard", "swaylock", "swayidle",
		"inter-font", "papirus-icon-theme", "power-profiles-daemon",
	}},
	{"bluetooth", "Bluetooth integration", []string{"bluez", "bluez-utils"}},
	{"icons", "Additional icon themes", []string{"breeze-icons"}},
	{"sddm", "SDDM login screen with Pixel Sakura", []string{"sddm", "qt6-multimedia", "qt6-multimedia-ffmpeg"}},
	{"picker", "Build the optional native wallpaper picker", []string{"cmake", "ninja", "gcc", "qt6-declarative"}},
}

type distribution interface {
	verify() error
	packages(map[string]bool) []string
	missing([]string) ([]string, error)
	install([]string) error
}

type cachyOS struct{}

func (cachyOS) verify() error {
	file, err := os.Open("/etc/os-release")
	if err != nil {
		return err
	}
	defer file.Close()
	scan := bufio.NewScanner(file)
	for scan.Scan() {
		if strings.Trim(scan.Text(), "\"") == "ID=cachyos" || strings.TrimPrefix(scan.Text(), "ID=") == "\"cachyos\"" {
			_, err := exec.LookPath("pacman")
			return err
		}
	}
	if err := scan.Err(); err != nil {
		return err
	}
	return errors.New(tr("this installer currently supports CachyOS"))
}

func (cachyOS) packages(selected map[string]bool) []string {
	all := []string{"quickshell", "niri", "python", "python-gobject", "python-pillow", "libxkbcommon",
		"qt6-declarative", "qt6-multimedia", "ttf-material-symbols-variable", "gsettings-desktop-schemas", "gcc", "pkgconf", "wayland", "xwayland-satellite"}
	for _, c := range components {
		if selected[c.id] {
			all = append(all, c.packages...)
		}
	}
	seen := map[string]bool{}
	unique := []string{}
	for _, pkg := range all {
		if !seen[pkg] {
			unique = append(unique, pkg)
			seen[pkg] = true
		}
	}
	return unique
}

func (cachyOS) missing(packages []string) ([]string, error) {
	out, err := exec.Command("pacman", "-Qq").Output()
	if err != nil {
		return nil, fmt.Errorf(tr("query package database: %w"), err)
	}
	installed := map[string]bool{}
	for _, pkg := range strings.Fields(string(out)) {
		installed[pkg] = true
	}
	var missing []string
	for _, pkg := range packages {
		if !installed[pkg] {
			missing = append(missing, pkg)
		}
	}
	return missing, nil
}

func (cachyOS) install(packages []string) error {
	if len(packages) == 0 {
		return nil
	}
	return command("", "sudo", append([]string{"pacman", "-S", "--needed", "--"}, packages...)...)
}

type compositor interface {
	name() string
	validate(string) error
	prepare(paths, string, bool) (string, string, error)
}

type niri struct{}

func (niri) name() string { return "Niri" }

func (niri) validate(file string) error {
	return command("", "niri", "validate", "--config", file)
}
