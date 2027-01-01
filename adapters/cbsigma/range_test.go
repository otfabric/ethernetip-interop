package main

import (
	"encoding/hex"
	"math"
	"testing"

	enip "github.com/cB-Sigma/enip"
)

// A value of the fixture that its type cannot hold is an error, not another value. So is an
// integer that reading it as a float64 may have changed: -9223372036854775809 is read as
// -9223372036854775808.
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
		{enip.TypeLINT, -(1<<53 - 1), "010000000000e0ff"}, {enip.TypeLINT, 1 << 53, ""}, {enip.TypeLINT, -(1 << 53), ""},
		{enip.TypeULINT, 1<<53 - 1, "ffffffffffff1f00"}, {enip.TypeULINT, 1 << 53, ""}, {enip.TypeULINT, -1, ""},
		{enip.TypeDINT, 1.5, ""}, {enip.TypeREAL, math.MaxFloat32, "ffff7f7f"}, {enip.TypeREAL, 1e100, ""}, {enip.TypeREAL, -1e39, ""},
		{enip.TypeDINT, math.NaN(), ""}, {enip.TypeDINT, math.Inf(1), ""},
		{enip.TypeREAL, 1.5, "0000c03f"}, {enip.TypeBOOL, 1, "01"},
	} {
		b, err := encodeAtomic(c.code, c.v)
		if got := hex.EncodeToString(b); got != c.want || (err == nil) != (c.want != "") {
			t.Errorf("0x%04X %v: %s, %v, want %q", c.code, c.v, got, err, c.want)
		}
	}
}
