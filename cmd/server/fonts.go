package main

import (
	_ "embed"
	"errors"
	"net/http"

	"github.com/phpdave11/gofpdf"
)

//go:embed assets/fonts/NotoSansSC.ttf
var notoSansSCFont []byte

// Noto Sans SC is distributed under the SIL Open Font License 1.1, whose §1 requires the
// license text to accompany the font. The font is embedded above, so embed the license too
// and expose it at /licenses/NotoSansSC-OFL.txt (the runtime image also ships it in /licenses/).
//
//go:embed assets/fonts/NotoSansSC-OFL.txt
var notoSansSCOFL []byte

// fontLicenseHandler serves the OFL text for the embedded font.
func fontLicenseHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/plain; charset=utf-8")
	w.Write(notoSansSCOFL)
}

const pdfTextFontFamily = "NotoSansSC"

func setPdfTextFont(pdf *gofpdf.Fpdf, size float64) error {
	if len(notoSansSCFont) == 0 {
		return errors.New("embedded font is missing")
	}
	pdf.AddUTF8FontFromBytes(pdfTextFontFamily, "", notoSansSCFont)
	if pdf.Err() {
		return pdf.Error()
	}
	pdf.SetFont(pdfTextFontFamily, "", size)
	if pdf.Err() {
		return pdf.Error()
	}
	return nil
}
