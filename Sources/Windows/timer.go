package main

var periods = [3]int{600, 1200, 3600}
var duration = [3]int{5, 20, 300}

type Timer struct {
	due             [3]int
	rest, remaining int
	paused          bool
}

func (t *Timer) start(i int) { t.rest = i; t.remaining = duration[i]; t.paused = false }
func (t *Timer) finish(later bool) {
	for j := 0; j <= t.rest; j++ {
		if later {
			if t.due[j] < 300 {
				t.due[j] = 300
			}
		} else {
			t.due[j] = periods[j]
		}
	}
	t.remaining = 0
}
func (t *Timer) next() int {
	n := 0
	for i, d := range t.due {
		if d <= t.due[n] {
			n = i
		}
	}
	return n
}
func (t *Timer) tick() {
	if t.paused {
		return
	}
	if t.remaining > 0 {
		t.remaining--
		if t.remaining == 0 {
			t.finish(false)
		}
		return
	}
	for i := range t.due {
		t.due[i]--
	}
	i := t.next()
	if t.due[i] <= 0 {
		t.start(i)
	}
}
