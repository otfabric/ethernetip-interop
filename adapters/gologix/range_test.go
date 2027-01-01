package main

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// A number that gologix cannot send is refused, and not sent as another one.
func TestNumbersOutOfRange(t *testing.T) {
	for _, args := range [][]string{
		{"get-attribute", "--host", "h", "--class", "65537", "--instance", "1", "--attribute", "7"},
		{"get-attribute", "--host", "h", "--class", "1", "--instance", "1", "--attribute", "0x10007"},
		{"multiple-get", "--host", "h", "--path", "@65537/1/7"},
		{"multiple-get", "--host", "h", "--path", "@1/1/65543"},
	} {
		if _, err := parseClientArgs(args[0], args[1:]); err == nil || !strings.Contains(err.Error(), "16 bits") {
			t.Errorf("%v: %v", args, err)
		}
	}
	if _, err := parseClientArgs("get-attribute", []string{"--host", "h", "--class", "65535", "--instance", "70000", "--attribute", "65535"}); err != nil {
		t.Error(err)
	}
}

func TestFixtureNumbersOutOfRange(t *testing.T) {
	good := `{"schemaVersion":"1.0","name":"x","slot":255,"identity":{"vendorId":65535,"deviceType":12,"productCode":65535,"revision":"1.1","serialNumber":4294967295,"productName":"x"}}`
	load := func(text string) error {
		path := filepath.Join(t.TempDir(), "fixture.json")
		if err := os.WriteFile(path, []byte(text), 0o600); err != nil {
			t.Fatal(err)
		}
		_, err := loadFixture(path)
		return err
	}
	if err := load(good); err != nil {
		t.Fatal(err)
	}
	for _, r := range [][2]string{{`"vendorId":65535`, `"vendorId":65536`}, {`"deviceType":12`, `"deviceType":-1`},
		{`"productCode":65535`, `"productCode":65536`}, {`"slot":255`, `"slot":256`}} {
		if err := load(strings.Replace(good, r[0], r[1], 1)); err == nil {
			t.Errorf("%s: accepted", r[1])
		}
	}
}
