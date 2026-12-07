package questboard

import (
	"strings"
	"testing"
)

var (
	alice = address("g1alice00000000000000000000000000000000")
	bob   = address("g1bob0000000000000000000000000000000000")
	carol = address("g1carol00000000000000000000000000000000")
)

func reset() {
	quests = nil
	nextID = 1
}

func expectPanic(t *testing.T, what string, f func()) {
	t.Helper()
	defer func() {
		if recover() == nil {
			t.Fatalf("expected panic: %s", what)
		}
	}()
	f()
}

func TestPostQuest(t *testing.T) {
	reset()
	id := postQuest(alice, "Slay the flaky test", "It fails every Friday.", "50 GNOT")
	if id != 1 {
		t.Fatalf("first quest ID = %d, want 1", id)
	}
	id2 := postQuest(bob, "Polish the tavern sign", "It is unreadable.", "")
	if id2 != 2 {
		t.Fatalf("second quest ID = %d, want 2", id2)
	}
	q := findQuest(1)
	if q == nil {
		t.Fatal("quest 1 not stored")
	}
	if q.Status != StatusOpen || q.Poster != alice || q.Title != "Slay the flaky test" {
		t.Fatalf("quest 1 stored wrong: %+v", q)
	}
	total, open, claimed, completed := GetCounts()
	if total != 2 || open != 2 || claimed != 0 || completed != 0 {
		t.Fatalf("counts = %d/%d/%d/%d, want 2/2/0/0", total, open, claimed, completed)
	}
}

func TestPostQuestEmptyTitle(t *testing.T) {
	reset()
	expectPanic(t, "empty title", func() {
		postQuest(alice, "  ", "description", "")
	})
	expectPanic(t, "empty description", func() {
		postQuest(alice, "title", "", "")
	})
}

func TestClaimQuest(t *testing.T) {
	reset()
	id := postQuest(alice, "Quest", "Do the thing.", "10 GNOT")
	claimQuest(bob, id)
	q := findQuest(id)
	if q.Status != StatusClaimed || q.Claimer != bob {
		t.Fatalf("after claim: status=%v claimer=%v", q.Status, q.Claimer)
	}
}

func TestClaimOwnQuest(t *testing.T) {
	reset()
	id := postQuest(alice, "Quest", "Do the thing.", "")
	expectPanic(t, "poster claiming own quest", func() {
		claimQuest(alice, id)
	})
}

func TestClaimTwice(t *testing.T) {
	reset()
	id := postQuest(alice, "Quest", "Do the thing.", "")
	claimQuest(bob, id)
	expectPanic(t, "claiming a claimed quest", func() {
		claimQuest(carol, id)
	})
	expectPanic(t, "claiming a missing quest", func() {
		claimQuest(bob, 999)
	})
}

func TestCompleteQuest(t *testing.T) {
	reset()
	id := postQuest(alice, "Quest", "Do the thing.", "")
	claimQuest(bob, id)
	completeQuest(alice, id)
	q := findQuest(id)
	if q.Status != StatusCompleted || q.Claimer != bob {
		t.Fatalf("after complete: status=%v claimer=%v", q.Status, q.Claimer)
	}
	_, _, _, completed := GetCounts()
	if completed != 1 {
		t.Fatalf("completed count = %d, want 1", completed)
	}
}

func TestCompleteByNonPoster(t *testing.T) {
	reset()
	id := postQuest(alice, "Quest", "Do the thing.", "")
	claimQuest(bob, id)
	expectPanic(t, "claimer completing", func() {
		completeQuest(bob, id)
	})
	expectPanic(t, "third party completing", func() {
		completeQuest(carol, id)
	})
}

func TestCompleteOpenQuest(t *testing.T) {
	reset()
	id := postQuest(alice, "Quest", "Do the thing.", "")
	expectPanic(t, "completing an unclaimed quest", func() {
		completeQuest(alice, id)
	})
}

func TestRender(t *testing.T) {
	reset()
	id := postQuest(alice, "Slay the flaky test", "It fails every Friday.", "50 GNOT")

	home := Render("")
	if !strings.Contains(home, "Slay the flaky test") {
		t.Fatal("home render does not list the posted quest")
	}
	if !strings.Contains(home, "1 total") {
		t.Fatal("home render does not show the quest count")
	}

	detail := Render("q/1")
	if !strings.Contains(detail, "It fails every Friday.") {
		t.Fatal("detail render does not show the description")
	}
	_ = id

	missing := Render("q/999")
	if !strings.Contains(missing, "Not found") {
		t.Fatal("unknown quest ID should render the not-found page")
	}
	bad := Render("nonsense")
	if !strings.Contains(bad, "Not found") {
		t.Fatal("unknown path should render the not-found page")
	}

	help := Render("help")
	if !strings.Contains(help, "PostQuest") {
		t.Fatal("help render does not explain posting")
	}
}
