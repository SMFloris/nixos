package cmd

import (
	"flag"
	"fmt"
	"regexp"
	"slices"
	"strings"
	"time"

	"github.com/zcag/odak/internal/model"
	"github.com/zcag/odak/internal/parser"
)

var createdSuffix = regexp.MustCompile(` (?i:\(created \d{4}-\d{2}-\d{2}\))$`)

func captureTitle(s string) string {
	return strings.TrimSpace(createdSuffix.ReplaceAllString(strings.TrimSpace(s), ""))
}

// Parse every task before changing the file. Separate tasks with --.
func runCapture(args []string) {
	today := time.Now().Format(time.DateOnly)
	var batch []*model.Item
	for {
		n := slices.Index(args, "--")
		if n < 0 {
			n = len(args)
		}
		if n == 0 || captureTitle(args[0]) == "" || strings.ContainsAny(args[0], "\r\n") {
			die(fmt.Errorf("usage: odak capture TITLE [flags] [-- TITLE [flags] ...]"))
		}
		item := &model.Item{Text: captureTitle(args[0]) + " (created " + today + ")"}
		f := flag.NewFlagSet("capture", flag.ContinueOnError)
		f.StringVar(&item.Section, "section", "Inbox", "task section")
		f.BoolVar(&item.Urgent, "urgent", false, "mark urgent")
		f.StringVar(&item.Deadline, "deadline", "", "YYYY-MM-DD")
		f.Func("tag", "task tag", func(tag string) error {
			item.Tags = append(item.Tags, tag)
			return nil
		})
		die(f.Parse(args[1:n]))
		if f.NArg() != 0 || strings.ContainsAny(strings.Join(args[1:n], ""), "\r\n") {
			die(fmt.Errorf("invalid flags after %q", args[0]))
		}
		if item.Deadline != "" {
			_, err := time.Parse(time.DateOnly, item.Deadline)
			die(err)
		}
		batch = append(batch, item)
		if n == len(args) {
			break
		}
		args = args[n+1:]
	}

	c := newClient()
	items, err := c.List("", "", "")
	die(err)
	for _, item := range batch {
		id := parser.ContentID(item)
		found := slices.IndexFunc(items, func(old *model.Item) bool {
			return old.ID == id || (!old.Done && old.ParentID == "" &&
				strings.EqualFold(captureTitle(old.Text), captureTitle(item.Text)))
		})
		if found >= 0 {
			fmt.Printf("Already exists: %s %s\n", items[found].ID, items[found].Text)
			continue
		}
		added, err := c.Create(item)
		die(err)
		saved, err := c.Get(added.ID)
		die(err)
		items = append(items, saved)
		fmt.Printf("Created %s in %s: %s\n", saved.ID, saved.Section, saved.Text)
	}
}
