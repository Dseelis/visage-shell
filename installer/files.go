package main

import (
	"encoding/json"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
)

type paths struct {
	source, home, config, state, data string
}

func environmentPath(name, fallback string) string {
	if value := os.Getenv(name); filepath.IsAbs(value) {
		return value
	}
	return fallback
}

func (p paths) installation() string { return filepath.Join(p.data, "visage-shell", "current") }
func (p paths) backups() string      { return filepath.Join(p.state, "visage-shell", "backups") }
func (p paths) niri() string         { return filepath.Join(p.config, "niri") }

func copyFile(source, destination string, mode fs.FileMode) error {
	input, err := os.Open(source)
	if err != nil {
		return err
	}
	defer input.Close()
	if err := os.MkdirAll(filepath.Dir(destination), 0755); err != nil {
		return err
	}
	output, err := os.OpenFile(destination, os.O_CREATE|os.O_TRUNC|os.O_WRONLY, mode.Perm())
	if err != nil {
		return err
	}
	_, err = io.Copy(output, input)
	closeErr := output.Close()
	if err != nil {
		return err
	}
	return closeErr
}

func copyTree(source, destination string) error {
	return filepath.WalkDir(source, func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		relative, err := filepath.Rel(source, path)
		if err != nil {
			return err
		}
		target := filepath.Join(destination, relative)
		if entry.IsDir() {
			if entry.Name() == "__pycache__" {
				return filepath.SkipDir
			}
			return os.MkdirAll(target, 0755)
		}
		if entry.Type()&os.ModeSymlink != 0 {
			link, err := os.Readlink(path)
			if err != nil {
				return err
			}
			return os.Symlink(link, target)
		}
		info, err := entry.Info()
		if err != nil {
			return err
		}
		if !info.Mode().IsRegular() {
			return fmt.Errorf(tr("unsupported file: %s"), path)
		}
		return copyFile(path, target, info.Mode())
	})
}

func copyExisting(source, destination string) error {
	info, err := os.Lstat(source)
	if os.IsNotExist(err) {
		return nil
	}
	if err != nil {
		return err
	}
	if info.Mode()&os.ModeSymlink != 0 {
		link, err := os.Readlink(source)
		if err != nil {
			return err
		}
		return os.Symlink(link, destination)
	}
	if info.IsDir() {
		return copyTree(source, destination)
	}
	return copyFile(source, destination, info.Mode())
}

func replaceLink(target, destination string) error {
	if err := os.MkdirAll(filepath.Dir(destination), 0755); err != nil {
		return err
	}
	folder, err := os.MkdirTemp(filepath.Dir(destination), ".visage-link-")
	if err != nil {
		return err
	}
	defer os.RemoveAll(folder)
	staged := filepath.Join(folder, "link")
	if err := os.Symlink(target, staged); err != nil {
		return err
	}
	if info, err := os.Lstat(destination); err == nil && info.IsDir() {
		// Rename away first, since replacing a directory with a symlink is not atomic.
		old := filepath.Join(folder, "old")
		if err := os.Rename(destination, old); err != nil {
			return err
		}
		if err := os.Rename(staged, destination); err != nil {
			_ = os.Rename(old, destination)
			return err
		}
		return nil
	}
	return os.Rename(staged, destination)
}

func replaceFile(source, destination string, mode fs.FileMode) error {
	if err := os.MkdirAll(filepath.Dir(destination), 0755); err != nil {
		return err
	}
	file, err := os.CreateTemp(filepath.Dir(destination), ".visage-")
	if err != nil {
		return err
	}
	name := file.Name()
	defer os.Remove(name)
	if err := file.Close(); err != nil {
		return err
	}
	if err := copyFile(source, name, mode); err != nil {
		return err
	}
	if err := os.Chmod(name, mode); err != nil {
		return err
	}
	return os.Rename(name, destination)
}

func saveAppearance(p paths, backup string) error {
	// Use the same snapshot and writer as Visage Core, including legacy settings.
	code := `import pathlib, runpy, sys
store = runpy.run_path(sys.argv[1])
config = {key: value for key, value in store["snapshot"]().items() if key in store["SECTIONS"]}
if config:
    store["write"](pathlib.Path(sys.argv[2]), config)`
	return command("", "python3", "-c", code, filepath.Join(p.source, "tools/config-store.py"), filepath.Join(backup, "appearance.json"))
}

func saveManifest(backup string, destinations map[string]string) error {
	encoded, err := json.MarshalIndent(destinations, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(filepath.Join(backup, "files.json"), encoded, 0600)
}

func (n niri) prepare(p paths, stage string, keep bool) (string, string, error) {
	active := filepath.Join(p.niri(), "config.kdl")
	if env := os.Getenv("NIRI_CONFIG"); filepath.IsAbs(env) {
		active = env
	}
	directory := filepath.Dir(active)
	candidate := filepath.Join(stage, "config.kdl")
	entries, err := os.ReadDir(directory)
	if err != nil && !os.IsNotExist(err) {
		return "", "", err
	}
	for _, entry := range entries {
		if entry.Name() == filepath.Base(active) || entry.Name() == "config.kdl" {
			continue
		}
		if err := os.Symlink(filepath.Join(directory, entry.Name()), filepath.Join(stage, entry.Name())); err != nil {
			return "", "", err
		}
	}
	fragments, err := filepath.Glob(filepath.Join(p.source, "system/niri/*.kdl"))
	if err != nil {
		return "", "", err
	}
	var includes []string
	for _, source := range fragments {
		name := filepath.Base(source)
		if name == "config.kdl" {
			continue
		}
		target := filepath.Join(stage, name)
		if _, err := os.Lstat(target); os.IsNotExist(err) {
			if err := copyFile(source, target, 0644); err != nil {
				return "", "", err
			}
		}
		if name != "my-de-rules.kdl" && name != "visage-shortcuts.kdl" {
			includes = append(includes, name)
		}
	}
	config, err := os.ReadFile(active)
	switch {
	case os.IsNotExist(err):
		config, err = os.ReadFile(filepath.Join(p.source, "system/niri/config.kdl"))
	case err == nil && !keep:
		config = []byte(integrateNiri(string(config), includes))
	}
	if err != nil {
		return "", "", err
	}
	if err := os.WriteFile(candidate, config, 0644); err != nil {
		return "", "", err
	}
	return candidate, active, n.validate(candidate)
}

func integrateNiri(config string, includes []string) string {
	active := map[string]bool{}
	hasShell := false
	for _, line := range strings.Split(config, "\n") {
		line = strings.TrimSpace(line)
		if strings.HasPrefix(line, "include ") {
			fields := strings.Fields(line)
			if len(fields) >= 2 {
				active[strings.Trim(fields[1], "\"")] = true
			}
		}
		if strings.HasPrefix(line, "spawn-at-startup ") || strings.HasPrefix(line, "spawn-sh-at-startup ") {
			hasShell = hasShell || strings.Contains(line, "quickshell") || strings.Contains(line, "\"qs\"")
		}
	}
	var additions []string
	for _, include := range includes {
		if !active[include] {
			additions = append(additions, fmt.Sprintf("include %q", include))
		}
	}
	if !hasShell {
		additions = append(additions, `spawn-at-startup "quickshell" "-n"`)
	}
	if len(additions) == 0 {
		return config
	}
	return strings.TrimRight(config, "\n") + "\n\n" + strings.Join(additions, "\n") + "\n"
}
