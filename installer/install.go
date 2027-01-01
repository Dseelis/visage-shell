package main

import (
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"slices"
	"strings"
)

var installLog io.Writer = io.Discard

func command(directory, name string, arguments ...string) error {
	cmd := exec.Command(name, arguments...)
	cmd.Dir = directory
	cmd.Stdin = os.Stdin
	cmd.Stdout = io.MultiWriter(os.Stdout, installLog)
	cmd.Stderr = io.MultiWriter(os.Stderr, installLog)
	if err := cmd.Run(); err != nil {
		return fmt.Errorf("%s: %w", name, err)
	}
	return nil
}

func phase(index int, title string) {
	fmt.Fprintf(io.MultiWriter(os.Stdout, installLog), "\n [%s%s] %d/6  %s\n", strings.Repeat("━", index), strings.Repeat("─", 6-index), index, title)
}

func buildRelease(p paths, directory string, selected map[string]bool) error {
	for _, name := range []string{"assets", "components", "core", "modules", "system", "tools"} {
		if err := copyTree(filepath.Join(p.source, name), filepath.Join(directory, name)); err != nil {
			return err
		}
	}
	for _, name := range []string{"LICENSE", "VERSION", "shell.qml", "first-setup.qml"} {
		if err := copyFile(filepath.Join(p.source, name), filepath.Join(directory, name), 0644); err != nil {
			return err
		}
	}

	formatter, err := exec.LookPath("qmlformat")
	if err != nil {
		formatter = "/usr/lib/qt6/bin/qmlformat"
	}
	// QML is loaded from source by Quickshell. Parse the entry points and the new setup module before publishing.
	qml := []string{filepath.Join(directory, "shell.qml"), filepath.Join(directory, "first-setup.qml")}
	wizard, err := filepath.Glob(filepath.Join(directory, "modules/setup/*.qml"))
	if err != nil {
		return err
	}
	cmd := exec.Command(formatter, append(qml, wizard...)...)
	cmd.Stdout, cmd.Stderr = io.Discard, io.MultiWriter(os.Stderr, installLog)
	if err := cmd.Run(); err != nil {
		return fmt.Errorf(tr("QML validation: %w"), err)
	}
	if err := command(directory, "python3", "-m", "compileall", "-q", "tools"); err != nil {
		return err
	}

	bin := filepath.Join(directory, "bin")
	if err := os.MkdirAll(bin, 0755); err != nil {
		return err
	}
	if err := command(directory, "cc", "-O2", "tools/night-light.c", "-o", filepath.Join(bin, "night-light"),
		"-lwayland-client", "-lm"); err != nil {
		return err
	}

	vendor := filepath.Join(p.source, "vendor/ryogami")
	if _, err := os.Stat(vendor); err == nil {
		if err := copyTree(vendor, filepath.Join(directory, "vendor/ryogami")); err != nil {
			return err
		}
	} else if selected["picker"] || !os.IsNotExist(err) {
		return err
	}
	if selected["picker"] {
		if err := command(directory, "python3", "tools/build-ryogami-picker.py", filepath.Join(directory, "ryogami")); err != nil {
			return err
		}
	}

	return nil
}

type change struct {
	source, destination, backup string
	link                        bool
	mode                        os.FileMode
}

func restoreChanges(changes []change, backup string) error {
	var problems []error
	for index := len(changes) - 1; index >= 0; index-- {
		entry := changes[index]
		if err := os.Remove(entry.destination); err != nil && !os.IsNotExist(err) {
			problems = append(problems, err)
			continue
		}
		if err := copyExisting(filepath.Join(backup, entry.backup), entry.destination); err != nil {
			problems = append(problems, err)
		}
	}
	return errors.Join(problems...)
}

func install(p paths, platform distribution, wm compositor, selected map[string]bool, keep bool) error {
	phase(1, tr("Dependencies"))
	missing, err := platform.missing(platform.packages(selected))
	if err != nil {
		return err
	}
	if err := platform.install(missing); err != nil {
		return err
	}

	phase(2, tr("Build Visage from source"))
	releases := filepath.Join(filepath.Dir(p.installation()), "releases")
	if err := os.MkdirAll(releases, 0755); err != nil {
		return err
	}
	release, err := os.MkdirTemp(releases, "build.")
	if err != nil {
		return err
	}
	installed := false
	defer func() {
		if !installed {
			_ = os.RemoveAll(release)
		}
	}()
	if err := buildRelease(p, release, selected); err != nil {
		return err
	}

	phase(3, tr("Validate Niri configuration"))
	stage, err := os.MkdirTemp("", "visage-niri-")
	if err != nil {
		return err
	}
	defer os.RemoveAll(stage)
	niriConfig, active, err := wm.prepare(p, stage, keep)
	if err != nil {
		return err
	}
	changes := []change{
		{release, p.installation(), "installed-release", true, 0},
		{p.installation(), filepath.Join(p.config, "quickshell"), "quickshell", true, 0},
		{filepath.Join(p.installation(), "tools/visage-core.py"), filepath.Join(p.home, ".local/libexec/visage-core"), "visage-core", true, 0},
		{filepath.Join(p.installation(), "tools/start-visage-setup.sh"), filepath.Join(p.home, ".local/bin/visage-setup"), "visage-setup", true, 0},
		{filepath.Join(release, "system/user/visage-core.service"), filepath.Join(p.config, "systemd/user/visage-core.service"), "visage-core.service", false, 0644},
		{filepath.Join(release, "system/user/visage-store.desktop"), filepath.Join(p.data, "applications/visage-store.desktop"), "visage-store.desktop", false, 0644},
	}
	if self, err := os.Executable(); err == nil {
		changes = append(changes, change{self, filepath.Join(p.home, ".local/bin/visage-installer"), "visage-installer", false, 0755})
	} else {
		return err
	}
	fragments, err := filepath.Glob(filepath.Join(p.source, "system/niri/*.kdl"))
	if err != nil {
		return err
	}
	for _, source := range fragments {
		name := filepath.Base(source)
		if name == "config.kdl" {
			continue
		}
		destination := filepath.Join(filepath.Dir(active), name)
		if _, err := os.Lstat(destination); os.IsNotExist(err) {
			changes = append(changes, change{source, destination, name, false, 0644})
		} else if err != nil {
			return err
		}
	}
	old, readErr := os.ReadFile(active)
	next, err := os.ReadFile(niriConfig)
	if err != nil {
		return err
	}
	if readErr != nil || string(old) != string(next) {
		changes = append(changes, change{niriConfig, active, "niri-config.kdl", false, 0644})
	}

	phase(4, tr("Back up existing settings"))
	if err := os.MkdirAll(p.backups(), 0700); err != nil {
		return err
	}
	backup, err := os.MkdirTemp(p.backups(), "install.")
	if err != nil {
		return err
	}
	manifest := map[string]string{}
	for _, entry := range changes {
		if err := copyExisting(entry.destination, filepath.Join(backup, entry.backup)); err != nil {
			return err
		}
		manifest[entry.backup] = entry.destination
	}
	if err := saveManifest(backup, manifest); err != nil {
		return err
	}
	if err := saveAppearance(p, backup); err != nil {
		return err
	}
	fmt.Println(" "+tr("Backup")+":", backup)

	phase(5, tr("Install configuration and launchers"))
	var applied []change
	for _, entry := range changes {
		if entry.link {
			err = replaceLink(entry.source, entry.destination)
		} else {
			err = replaceFile(entry.source, entry.destination, entry.mode)
		}
		if err != nil {
			rollback := restoreChanges(applied, backup)
			if rollback != nil {
				installed = true
			}
			return errors.Join(err, rollback)
		}
		applied = append(applied, entry)
	}
	installed = true

	phase(6, tr("Session integration"))
	if selected["sddm"] {
		if err := command(release, "python3", "tools/sddm-theme.py", "install-default"); err != nil {
			return fmt.Errorf(tr("Visage installed, but SDDM could not be configured: %w"), err)
		}
	}
	if os.Getenv("WAYLAND_DISPLAY") != "" && os.Getenv("NIRI_SOCKET") != "" {
		if err := command(release, "bash", "tools/start-visage-core.sh"); err != nil {
			fmt.Fprintln(os.Stderr, tr("Visage Core will retry on the next Niri login:"), err)
		}
		if !slices.ContainsFunc(changes, func(entry change) bool { return entry.destination == active }) {
			fmt.Println(" " + tr("Restart Quickshell or log in again to load this release."))
		}
	}
	fmt.Println(" " + tr("First Setup opens automatically the next time Visage starts in Niri."))
	return nil
}
