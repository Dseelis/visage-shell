package main

import (
	"bufio"
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
)

func prompt(input *bufio.Reader, message string) (string, error) {
	fmt.Print(message)
	line, err := input.ReadString('\n')
	if errors.Is(err, io.EOF) && len(line) > 0 {
		err = nil
	}
	return strings.TrimSpace(line), err
}

func chooseProfile(input *bufio.Reader, profile string, custom string) (map[string]bool, error) {
	if profile == "" {
		fmt.Printf("  1  %s\n  2  %s\n  3  %s\n", tr("Recommended"), tr("Full"), tr("Custom"))
		reply, err := prompt(input, " "+tr("Profile [1]: "))
		if err != nil {
			return nil, err
		}
		switch reply {
		case "", "1":
			profile = "recommended"
		case "2":
			profile = "full"
		case "3":
			profile = "custom"
		default:
			return nil, fmt.Errorf(tr("unknown choice: %s"), reply)
		}
	}
	selected := map[string]bool{}
	switch profile {
	case "recommended":
		selected["desktop"] = true
	case "full":
		for _, c := range components {
			selected[c.id] = true
		}
	case "custom":
		if custom == "" {
			for index, c := range components {
				fmt.Printf("  %d  %-10s %s\n", index+1, c.id, tr(c.title))
			}
			reply, err := prompt(input, " "+tr("Components (space-separated): "))
			if err != nil {
				return nil, err
			}
			custom = reply
		}
		for _, item := range strings.Fields(strings.ReplaceAll(custom, ",", " ")) {
			matched := false
			for index, c := range components {
				if item == c.id || item == strconv.Itoa(index+1) {
					selected[c.id] = true
					matched = true
					break
				}
			}
			if !matched {
				return nil, fmt.Errorf(tr("unknown component %q"), item)
			}
		}
	default:
		return nil, fmt.Errorf(tr("unknown profile %q"), profile)
	}
	return selected, nil
}

func doctor(platform distribution) {
	if err := platform.verify(); err != nil {
		fmt.Println(" "+tr("Distribution")+":", err)
	} else {
		fmt.Println(" " + tr("Distribution") + ": CachyOS")
	}
	for _, tool := range []string{"niri", "quickshell", "python3", "nmcli", "wpctl", "cc", "systemctl"} {
		_, err := exec.LookPath(tool)
		fmt.Printf(" %-14s %s\n", tool, status(err == nil))
	}
	for _, name := range []string{"NIRI_SOCKET", "WAYLAND_DISPLAY", "XDG_RUNTIME_DIR"} {
		fmt.Printf(" %-14s %s\n", name, status(os.Getenv(name) != ""))
	}
	if dir := os.Getenv("XDG_RUNTIME_DIR"); dir != "" {
		info, err := os.Stat(filepath.Join(dir, "visage-core.sock"))
		fmt.Printf(" %-14s %s\n", "Visage Core", status(err == nil && info.Mode()&os.ModeSocket != 0))
	}
	fmt.Println(" " + tr("First Setup logs") + ": qs log --path ~/.config/quickshell/first-setup.qml")
	if home, err := os.UserHomeDir(); err == nil {
		fmt.Println(" "+tr("Installer log")+":", filepath.Join(environmentPath("XDG_STATE_HOME", filepath.Join(home, ".local/state")), "visage-shell/install.log"))
	}
}

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, "Visage:", err)
		os.Exit(1)
	}
}

func run() error {
	source := flag.String("source", "", tr("Visage Shell source directory"))
	profile := flag.String("profile", "", tr("recommended, full, or custom"))
	custom := flag.String("components", "", tr("comma-separated custom components"))
	dry := flag.Bool("dry-run", false, tr("show changes without installing"))
	keep := flag.Bool("keep-niri", false, tr("keep config.kdl unchanged if it exists"))
	skipSDDM := flag.Bool("skip-sddm", false, tr("leave SDDM unchanged"))
	yes := flag.Bool("yes", false, tr("approve the displayed installation plan"))
	diagnose := flag.Bool("doctor", false, tr("show environment and service diagnostics"))
	flag.Parse()
	platform, wm := cachyOS{}, niri{}
	if *diagnose {
		doctor(platform)
		return nil
	}
	if os.Geteuid() == 0 {
		return errors.New(tr("run as your desktop user"))
	}
	if err := platform.verify(); err != nil {
		return err
	}
	home, err := os.UserHomeDir()
	if err != nil {
		return err
	}
	config := environmentPath("XDG_CONFIG_HOME", filepath.Join(home, ".config"))
	data := environmentPath("XDG_DATA_HOME", filepath.Join(home, ".local/share"))
	state := environmentPath("XDG_STATE_HOME", filepath.Join(home, ".local/state"))
	if *source == "" {
		*source = filepath.Join(data, "visage-shell", "current")
	}
	path, err := filepath.Abs(*source)
	if err != nil {
		return err
	}
	version, err := os.ReadFile(filepath.Join(path, "VERSION"))
	if err != nil {
		return fmt.Errorf(tr("check Visage source: %w"), err)
	}
	p := paths{source: path, home: home, config: config, data: data, state: state}
	if _, err := os.Stat(filepath.Join(path, "first-setup.qml")); err != nil {
		return err
	}
	if *yes && *profile == "" {
		*profile = "recommended"
	}
	input := bufio.NewReader(os.Stdin)
	ink, reset := "", ""
	if info, err := os.Stdout.Stat(); err == nil && info.Mode()&os.ModeCharDevice != 0 && os.Getenv("NO_COLOR") == "" {
		ink, reset = "\x1b[38;2;228;152;121m", "\x1b[0m"
	}
	fmt.Printf("%s  \\  /   VISAGE SHELL\n   \\/    %s%s\n", ink, strings.TrimSpace(string(version)), reset)
	fmt.Println(" "+tr("System")+": CachyOS /", wm.name())
	selected, err := chooseProfile(input, *profile, *custom)
	if err != nil {
		return err
	}
	if *skipSDDM {
		delete(selected, "sddm")
	}
	missing, err := platform.missing(platform.packages(selected))
	if err != nil {
		return err
	}
	fmt.Println(" "+tr("Source")+":", path)
	fmt.Println(" "+tr("Target")+":", p.installation())
	if len(missing) > 0 {
		fmt.Println(" "+tr("Packages to install")+":", strings.Join(missing, " "))
		if _, err := exec.LookPath("sudo"); err != nil {
			return errors.New(tr("sudo is required to install packages"))
		}
	}
	if _, err := os.Lstat(p.installation()); err == nil {
		fmt.Println(" " + tr("Mode: update existing installation"))
	}
	for _, c := range components {
		if selected[c.id] {
			fmt.Printf(" + %s\n", tr(c.title))
		}
	}
	if *dry {
		return nil
	}
	if !*yes {
		reply, err := prompt(input, " "+tr("Start installation? [y/N] "))
		if err != nil {
			return err
		}
		switch strings.ToLower(reply) {
		case "y", "yes", "д", "да", "т", "так":
		default:
			return nil
		}
	}
	logDir := filepath.Join(p.state, "visage-shell")
	if err := os.MkdirAll(logDir, 0700); err != nil {
		return err
	}
	log, err := os.OpenFile(filepath.Join(logDir, "install.log"), os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0600)
	if err != nil {
		return err
	}
	defer func() { installLog = io.Discard; _ = log.Close() }()
	installLog = log
	fmt.Fprintf(log, "\nVisage %s (%s)\n", strings.TrimSpace(string(version)), wm.name())
	err = install(p, platform, wm, selected, *keep)
	if err != nil {
		fmt.Fprintln(log, err)
	}
	return err
}
