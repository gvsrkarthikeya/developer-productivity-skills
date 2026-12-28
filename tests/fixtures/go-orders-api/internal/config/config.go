// Package config loads the service settings from a JSON file.
package config

import (
	"encoding/json"
	"fmt"
	"os"
)

// Config holds the service settings.
type Config struct {
	Listen       string `json:"listen"`
	APIKey       string `json:"api_key"`
	SlotCapacity int    `json:"slot_capacity"`
}

// Load reads the settings at path and fills in defaults.
func Load(path string) (Config, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return Config{}, fmt.Errorf("config: %w", err)
	}
	c := Config{Listen: ":8080", SlotCapacity: 24}
	if err := json.Unmarshal(data, &c); err != nil {
		return Config{}, fmt.Errorf("config %s: %w", path, err)
	}
	if c.APIKey == "" {
		return Config{}, fmt.Errorf("config %s: api_key is required", path)
	}
	if c.SlotCapacity < 1 {
		return Config{}, fmt.Errorf("config %s: slot_capacity must be at least 1", path)
	}
	return c, nil
}
