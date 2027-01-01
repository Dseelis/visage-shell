package main

import (
	"bufio"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
)

func TestIntegrateNiriPreservesExistingConfig(t *testing.T) {
	base := "include \"visage-keyboard.kdl\"\nspawn-at-startup \"quickshell\" \"-n\"\nlayout { gaps 22; }\n"
	result := integrateNiri(base, []string{"visage-keyboard.kdl", "visage-outputs.kdl"})
	if !strings.HasPrefix(result, strings.TrimSpace(base)) {
		t.Fatal("existing configuration was replaced")
	}
	if strings.Count(result, "quickshell") != 1 || strings.Count(result, "visage-keyboard.kdl") != 1 {
		t.Fatal("startup or include was duplicated")
	}
	if !strings.Contains(result, `include "visage-outputs.kdl"`) {
		t.Fatal("missing outputs include")
	}
	if integrateNiri(result, []string{"visage-keyboard.kdl", "visage-outputs.kdl"}) != result {
		t.Fatal("upgrade is not idempotent")
	}
}

func TestCustomProfile(t *testing.T) {
	input := bufio.NewReader(strings.NewReader(""))
	choices, err := chooseProfile(input, "custom", "desktop,2")
	if err != nil || !choices["desktop"] || !choices["bluetooth"] || choices["sddm"] {
		t.Fatalf("unexpected choices: %v (%v)", choices, err)
	}
	choices, err = chooseProfile(input, "recommended", "")
	if err != nil || !choices["desktop"] || len(choices) != 1 {
		t.Fatalf("unexpected recommended profile: %v (%v)", choices, err)
	}
	if _, err := chooseProfile(input, "custom", "unknown"); err == nil {
		t.Fatal("accepted unknown component")
	}
}

func TestRestoreConfigReplacedBySymlink(t *testing.T) {
	dir := t.TempDir()
	destination := filepath.Join(dir, "quickshell")
	if err := os.Mkdir(destination, 0755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(destination, "shell.qml"), []byte("user settings"), 0600); err != nil {
		t.Fatal(err)
	}
	if err := copyExisting(destination, filepath.Join(dir, "backup")); err != nil {
		t.Fatal(err)
	}
	if err := replaceLink("/some/other/config", destination); err != nil {
		t.Fatal(err)
	}
	if err := restoreChanges([]change{{destination: destination, backup: "backup"}}, dir); err != nil {
		t.Fatal(err)
	}
	data, err := os.ReadFile(filepath.Join(destination, "shell.qml"))
	if err != nil || string(data) != "user settings" {
		t.Fatalf("restore: %q (%v)", data, err)
	}
}

type stagedPlatform struct{}

func (stagedPlatform) verify() error                      { return nil }
func (stagedPlatform) packages(map[string]bool) []string  { return nil }
func (stagedPlatform) missing([]string) ([]string, error) { return nil, nil }
func (stagedPlatform) install([]string) error             { return nil }

func TestInstallAndUpdateInStaging(t *testing.T) {
	for _, executable := range []string{"niri", "python3", "cc"} {
		if _, err := exec.LookPath(executable); err != nil {
			t.Skip(err)
		}
	}
	source, err := filepath.Abs("..")
	if err != nil {
		t.Fatal(err)
	}
	home := t.TempDir()
	p := paths{source: source, home: home, config: filepath.Join(home, "config"),
		state: filepath.Join(home, "state"), data: filepath.Join(home, "share")}
	t.Setenv("XDG_CONFIG_HOME", p.config)
	t.Setenv("NIRI_CONFIG", "")
	t.Setenv("NIRI_SOCKET", "")
	t.Setenv("WAYLAND_DISPLAY", "")

	legacy := filepath.Join(p.config, "my-de/appearance.json")
	if err := os.MkdirAll(filepath.Dir(legacy), 0755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(legacy, []byte(`{"theme":{"amaterasu":{"name":"Existing setup"}}}`), 0600); err != nil {
		t.Fatal(err)
	}
	if err := install(p, stagedPlatform{}, niri{}, nil, false); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(filepath.Join(p.installation(), "bin/night-light")); err != nil {
		t.Fatal(err)
	}

	config := filepath.Join(p.niri(), "config.kdl")
	active, err := os.ReadFile(config)
	if err != nil {
		t.Fatal(err)
	}
	active = append(active, []byte("\n// User-specific update marker\n")...)
	if err := os.WriteFile(config, active, 0600); err != nil {
		t.Fatal(err)
	}
	if err := install(p, stagedPlatform{}, niri{}, nil, false); err != nil {
		t.Fatal(err)
	}
	updated, err := os.ReadFile(config)
	if err != nil || !strings.Contains(string(updated), "User-specific update marker") {
		t.Fatalf("custom config was lost: %v", err)
	}
	backups, err := filepath.Glob(filepath.Join(p.backups(), "install.*/appearance.json"))
	if err != nil || len(backups) != 2 {
		t.Fatalf("setup backups missing: %v", err)
	}
	for _, path := range backups {
		body, err := os.ReadFile(path)
		if err != nil || !strings.Contains(string(body), "Existing setup") || strings.Contains(string(body), "amaterasu") {
			t.Fatalf("migration backup invalid: %s %v", body, err)
		}
	}
}
