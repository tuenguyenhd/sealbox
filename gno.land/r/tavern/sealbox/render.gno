package sealbox

import (
	"chain/runtime"
	"encoding/base64"
	"strconv"
	"strings"

	"gno.land/p/nt/markdown/sanitize/v0"
	"gno.land/p/nt/svg/v0"
	"gno.land/p/nt/ufmt/v0"
	"gno.land/p/tavern/sealbox"
)

// realmURL is this realm's path on gnoweb. scripts/set-namespace.sh rewrites
// it together with the import paths.
const realmURL = "/r/tavern/sealbox"

const latestShown = 10

// Render paths:
//
//	""                home: what it is, totals, latest boxes
//	"box/<id>"        one box as a card, with top-up, transfer and open links
//	"owner/<address>" boxes held by an address
func Render(path string) string {
	switch {
	case path == "":
		return renderHome()
	case strings.HasPrefix(path, "box/"):
		return renderBox(strings.TrimPrefix(path, "box/"))
	case strings.HasPrefix(path, "owner/"):
		return renderOwner(strings.TrimPrefix(path, "owner/"))
	}
	return notFound()
}

func renderHome() string {
	var b strings.Builder
	b.WriteString("# Sealbox\n\n")
	b.WriteString("A box of GNOT that is a standard GRC721 NFT. Whoever holds the token owns what is inside and can open it; ")
	b.WriteString("passing it on moves the token, never the coins.\n\n")
	b.WriteString(ufmt.Sprintf("**%s** in %d unopened boxes · %d opened · minimum box %s\n\n",
		gnot(boxes.Total()), boxes.Live(), boxes.Opened(), gnot(MinSeal)))
	b.WriteString("[Seal a box](" + realmURL + "$help&func=Seal&note=&notBefore=0) — set the amount to send in your wallet.\n\n")

	b.WriteString("## Latest boxes\n\n")
	if boxes.Live() == 0 {
		b.WriteString("No unopened boxes.\n")
		return b.String()
	}
	b.WriteString("| Box | Inside | Holder | Note |\n| --- | ---: | --- | --- |\n")
	n := 0
	boxes.IterateNewest(func(x sealbox.Box) bool {
		owner, _ := token.OwnerOf(tid(x.ID))
		b.WriteString(ufmt.Sprintf("| [#%d](%s:box/%d) | %s | %s | %s |\n",
			x.ID, realmURL, x.ID, gnot(x.Amount), ownerLink(owner), cellText(x.Note)))
		n++
		return n == latestShown
	})
	return b.String()
}

func renderBox(raw string) string {
	id, err := strconv.ParseUint(raw, 10, 64)
	if err != nil || id == 0 || id > boxes.LastID() {
		return notFound()
	}
	x, ok := boxes.Get(id)
	if !ok {
		return ufmt.Sprintf("# Box #%d was opened\n\nIts token is burned and its coins went to the holder who opened it.\n\n[All boxes](%s)\n", id, realmURL)
	}
	owner, _ := token.OwnerOf(tid(id))
	height := runtime.ChainHeight()

	var b strings.Builder
	b.WriteString(ufmt.Sprintf("# Box #%d\n\n", id))
	b.WriteString(card(x, owner, height))
	b.WriteString("\n\n")
	b.WriteString(ufmt.Sprintf("- Inside: **%s**\n", gnot(x.Amount)))
	b.WriteString("- Holder: " + ownerLink(owner) + "\n")
	b.WriteString(ufmt.Sprintf("- Sealed by %s at block %d", ownerLink(x.Sealer), x.SealedAt))
	if x.TopUps > 0 {
		b.WriteString(ufmt.Sprintf(", topped up %d times", x.TopUps))
	}
	b.WriteString("\n")
	if x.NotBefore > height {
		b.WriteString(ufmt.Sprintf("- Locked until block %d (now %d)\n", x.NotBefore, height))
	}
	if x.Note != "" {
		b.WriteString("- Note: " + sanitize.InlineText(x.Note) + "\n")
	}

	t := strconv.FormatUint(id, 10)
	b.WriteString("\n## Actions\n\n")
	b.WriteString("- [Top up](" + realmURL + "$help&func=TopUp&id=" + t + ") — anyone; set the amount in your wallet\n")
	b.WriteString("- [Transfer](" + realmURL + "$help&func=TransferFrom&from=" + owner.String() + "&to=&tokenID=" + t + ") — holder or approved operator\n")
	b.WriteString("- [Open](" + realmURL + "$help&func=Open&id=" + t + ") — holder only; burns the token and pays out everything inside\n")
	return b.String()
}

func renderOwner(raw string) string {
	addr := address(raw)
	if !addr.IsValid() {
		return notFound()
	}
	var b strings.Builder
	b.WriteString(ufmt.Sprintf("# Boxes held by %s\n\n", short(addr)))
	var sum int64
	var rows []string
	// Walks every live box: fine for a page, never used in a transaction.
	boxes.IterateNewest(func(x sealbox.Box) bool {
		if owner, _ := token.OwnerOf(tid(x.ID)); owner == addr {
			rows = append(rows, ufmt.Sprintf("| [#%d](%s:box/%d) | %s | %s |", x.ID, realmURL, x.ID, gnot(x.Amount), cellText(x.Note)))
			sum += x.Amount
		}
		return false
	})
	if len(rows) == 0 {
		b.WriteString("No boxes.\n")
		return b.String()
	}
	b.WriteString(ufmt.Sprintf("%d boxes holding %s.\n\n", len(rows), gnot(sum)))
	b.WriteString("| Box | Inside | Note |\n| --- | ---: | --- |\n")
	b.WriteString(strings.Join(rows, "\n") + "\n")
	return b.String()
}

// card draws the box as an SVG gift card.
// card is the box card as a markdown image, for gnoweb pages.
func card(x sealbox.Box, owner address, height int64) string {
	return cardCanvas(x, owner, height).Render("Sealbox #" + strconv.FormatUint(x.ID, 10))
}

// cardDataURI is the same card as a data: URI, which wallets such as Adena
// use directly as the NFT image.
func cardDataURI(x sealbox.Box, owner address, height int64) string {
	svgText := cardCanvas(x, owner, height).String()
	return "data:image/svg+xml;base64," + base64.StdEncoding.EncodeToString([]byte(svgText))
}

func cardCanvas(x sealbox.Box, owner address, height int64) *svg.Canvas {
	c := svg.NewCanvas(360, 200)
	c.AddStyle("text", "font-family:sans-serif")
	c.AddStyle(".big", "font-size:30px;font-weight:bold")
	c.AddStyle(".small", "font-size:12px")
	c.Append(
		svg.NewRectangle(0, 0, 360, 200, "#1f2a44"),
		svg.NewRectangle(166, 0, 28, 200, "#e8a33d"),
		svg.NewRectangle(0, 86, 360, 28, "#e8a33d"),
		svg.NewText(20, 40, "SEALBOX #"+strconv.FormatUint(x.ID, 10), "#ffffff").WithClass("small"),
		svg.NewText(20, 75, gnot(x.Amount), "#ffffff").WithClass("big"),
		svg.NewText(20, 150, "held by "+short(owner), "#c9d1e6").WithClass("small"),
	)
	status := "ready to open"
	if x.NotBefore > height {
		status = "locked until block " + strconv.FormatInt(x.NotBefore, 10)
	}
	c.Append(svg.NewText(20, 175, status, "#c9d1e6").WithClass("small"))
	if x.Note != "" {
		c.Append(svg.NewText(210, 150, xmlText(clip(x.Note, 18)), "#ffffff").WithClass("small"))
	}
	return c
}

// clip shortens s to n characters, adding "…" when it cuts.
func clip(s string, n int) string {
	r := []rune(s)
	if len(r) <= n {
		return s
	}
	return string(r[:n-1]) + "…"
}

// xmlText escapes user text placed inside the SVG, which the svg package
// writes verbatim.
func xmlText(s string) string {
	s = strings.ReplaceAll(s, "&", "&amp;")
	s = strings.ReplaceAll(s, "<", "&lt;")
	s = strings.ReplaceAll(s, ">", "&gt;")
	s = strings.ReplaceAll(s, `"`, "&quot;")
	return strings.ReplaceAll(s, "'", "&apos;")
}

// gnot formats ugnot as GNOT with up to six decimals.
func gnot(u int64) string {
	whole := strconv.FormatInt(u/1000000, 10)
	frac := u % 1000000
	if frac == 0 {
		return whole + " GNOT"
	}
	f := strconv.FormatInt(frac+1000000, 10)[1:]
	return whole + "." + strings.TrimRight(f, "0") + " GNOT"
}

func ownerLink(a address) string {
	if a == "" {
		return "nobody"
	}
	return ufmt.Sprintf("[%s](%s:owner/%s)", short(a), realmURL, a)
}

// cellText makes a note safe inside a table cell.
func cellText(s string) string { return sanitize.TableCell(s) }

func short(a address) string {
	s := a.String()
	if len(s) <= 12 {
		return s
	}
	return s[:6] + "…" + s[len(s)-4:]
}

func notFound() string {
	return "# Not found\n\n[All boxes](" + realmURL + ")\n"
}
