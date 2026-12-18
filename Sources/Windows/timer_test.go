package main

import "testing"

func TestRhythm(t *testing.T) {
	c := Timer{due: periods}
	for _, k := range []int{0, 1, 0, 1, 0, 2} {
		for i := 0; i < 600; i++ {
			c.tick()
		}
		if c.rest != k || c.remaining != duration[k] {
			t.Fatal(c)
		}
		c.finish(false)
	}
	c.paused = true
	c.tick()
	if c.due != periods {
		t.Fatal(c)
	}
	c.start(1)
	c.due[1] = 0
	c.finish(true)
	if c.due[1] != 300 {
		t.Fatal(c)
	}
}
