package input

import "testing"

func TestNormalizePhone(t *testing.T) {
	cases := []struct {
		raw   string
		phone string
		ok    bool
	}{
		{"+77000001234", "+77000001234", true},
		{"87000001234", "+77000001234", true},
		{"77000001234", "+77000001234", true},
		{"+7 700 000 12 34", "+77000001234", true},
		{"8 (700) 000-12-34", "+77000001234", true},
		{"+7(700)000-12-34", "+77000001234", true},
		{" +7 700 0001234 ", "+77000001234", true},
		{"+7\u00a0700\u00a0000\u00a012\u00a034", "+77000001234", true},

		{"", "", false},
		{"hello", "", false},
		{"+7700000123", "", false},
		{"+770000012345", "", false},
		{"8700000123", "", false},
		{"7000001234", "", false},
		{"+87000001234", "", false},
		{"+17000001234", "", false},
		{"007000001234", "", false},
		{"+7700000123a", "", false},
		{"+7.700.000.12.34", "", false},
		{"+7700000123\x00", "", false},
		{"+7700٠٠٠١٢٣٤", "", false},
	}
	for _, tc := range cases {
		phone, ok := NormalizePhone(tc.raw)
		if phone != tc.phone || ok != tc.ok {
			t.Errorf("NormalizePhone(%q) = %q, %v; want %q, %v", tc.raw, phone, ok, tc.phone, tc.ok)
		}
	}
}
