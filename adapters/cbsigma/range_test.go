package main

import (
	"encoding/hex"
	"math"
	"testing"

	enip "github.com/cB-Sigma/enip"
)

// A value of the fixture that its type cannot hold is an error, not another value.
func TestEncodeAtomicRange(t *testing.T) {
	for _, c := range []struct {
		code uint16
		v    float64
		want string // empty: an error
	}{
		{enip.TypeSINT, -128, "80"}, {enip.TypeSINT, 128, ""}, {enip.TypeSINT, -129, ""},
		{enip.TypeUSINT, 255, "ff"}, {enip.TypeUSINT, 256, ""}, {enip.TypeUSINT, -1, ""},
		{enip.TypeINT, -32768, "0080"}, {enip.TypeINT, 32768, ""},
		{enip.TypeUINT, 65535, "ffff"}, {enip.TypeUINT, 65536, ""},
		{enip.TypeDINT, math.MinInt32, "00000080"}, {enip.TypeDINT, math.MaxInt32 + 1, ""},
		{enip.TypeUDINT, math.MaxUint32, "ffffffff"}, {enip.TypeUDINT, math.MaxUint32 + 1, ""},
		{enip.TypeDWORD, math.MaxUint32, "ffffffff"}, {enip.TypeDWORD, -1, ""},
		{enip.TypeLINT, math.MinInt64, "0000000000000080"}, {enip.TypeLINT, 1 << 63, ""},
		{enip.TypeULINT, 1 << 63, "0000000000000080"}, {enip.TypeULINT, 1 << 64, ""}, {enip.TypeULINT, -1, ""},
		{enip.TypeDINT, math.NaN(), ""}, {enip.TypeDINT, math.Inf(1), ""},
		{enip.TypeREAL, 1.5, "0000c03f"}, {enip.TypeBOOL, 1, "01"},
	} {
		b, err := encodeAtomic(c.code, c.v)
		if got := hex.EncodeToString(b); got != c.want || (err == nil) != (c.want != "") {
			t.Errorf("0x%04X %v: %s, %v, want %q", c.code, c.v, got, err, c.want)
		}
	}
}
