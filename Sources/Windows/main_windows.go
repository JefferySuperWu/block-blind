package main

import (
	"fmt"
	"runtime"
	"syscall"
	"unsafe"
)

var user = syscall.NewLazyDLL("user32.dll")

func call(name string, p ...uintptr) uintptr { v, _, _ := user.NewProc(name).Call(p...); return v }
func str(s string) *uint16                   { v, _ := syscall.UTF16PtrFromString(s); return v }

type winClass struct {
	style                              uint32
	proc                               uintptr
	extra, winExtra                    int32
	instance, icon, cursor, background uintptr
	menu, name                         *uint16
}
type message struct {
	hwnd    uintptr
	id      uint32
	w, l    uintptr
	time    uint32
	x, y    int32
	private uint32
}

var app, label, btn, font, instance uintptr
var c = Timer{due: periods}
var names = [3]string{"完整眨眼", "远眺放松", "起身休息"}
var tips = [3]string{"轻轻闭眼，再自然睁开。", "看看 6 米外的景物。", "离开屏幕，起身走一走。"}

func set(h uintptr, s string) {
	p := str(s)
	call("SetWindowTextW", h, uintptr(unsafe.Pointer(p)))
	runtime.KeepAlive(p)
}
func create(class, title string, style, x, y, w, h, parent, id uintptr) uintptr {
	cl, txt := str(class), str(title)
	v := call("CreateWindowExW", 0, uintptr(unsafe.Pointer(cl)), uintptr(unsafe.Pointer(txt)), style, x, y, w, h, parent, id, instance, 0)
	runtime.KeepAlive(cl)
	runtime.KeepAlive(txt)
	if v == 0 {
		panic("CreateWindowExW")
	}
	if parent != 0 {
		call("SendMessageW", v, 0x30, font, 1)
	}
	return v
}
func render() {
	i := c.next()
	n := c.due[i]
	s := "下次" + names[i]
	b := "暂停提醒"
	if c.paused {
		s = "已暂停"
		b = "继续提醒"
	} else if c.remaining > 0 {
		s = tips[c.rest]
		n = c.remaining
		b = "跳过本次"
	}
	set(label, fmt.Sprintf("%s    %02d:%02d", s, n/60, n%60))
	set(btn, b)
}

var previous uintptr

func proc(h, msg, w, l uintptr) uintptr {
	switch msg {
	case 0x113:
		if w != 1 {
			return 0
		}
		was := c.remaining
		var idle = struct{ size, last uint32 }{8, 0}
		now, _, _ := syscall.NewLazyDLL("kernel32.dll").NewProc("GetTickCount").Call()
		away := call("GetLastInputInfo", uintptr(unsafe.Pointer(&idle))) != 0 && uint32(now)-idle.last >= 120000
		if away && uint32(now)-idle.last >= 300000 && was == 0 {
			c.due = periods
		}
		if !away || was > 0 {
			c.tick()
		}
		if was == 0 && c.remaining > 0 {
			previous = call("IsIconic", app)
			call("ShowWindow", app, 9)
			call("SetWindowPos", app, ^uintptr(0), 0, 0, 0, 0, 19)
		}
		if was > 0 && c.remaining == 0 {
			restore()
		}
		render()
		return 0
	case 0x111:
		switch id := w & 65535; id {
		case 1, 2, 3:
			c.start(int(id) - 1)
		case 4:
			if c.remaining > 0 {
				c.finish(false)
				restore()
			} else {
				c.paused = !c.paused
			}
		case 5:
			if c.remaining > 0 {
				c.finish(true)
				restore()
			}
		}
		render()
		return 0
	case 2:
		call("PostQuitMessage", 0)
		return 0
	}
	return call("DefWindowProcW", h, msg, w, l)
}
func restore() {
	call("SetWindowPos", app, ^uintptr(1), 0, 0, 0, 0, 19)
	if previous != 0 {
		call("ShowWindow", app, 6)
		previous = 0
	}
}
func main() {
	runtime.LockOSThread()
	instance, _, _ = syscall.NewLazyDLL("kernel32.dll").NewProc("GetModuleHandleW").Call(0)
	font, _, _ = syscall.NewLazyDLL("gdi32.dll").NewProc("GetStockObject").Call(17)
	wc := winClass{proc: syscall.NewCallback(proc), instance: instance, cursor: call("LoadCursorW", 0, 32512), background: 16, name: str("BlockBlindWindow")}
	if call("RegisterClassW", uintptr(unsafe.Pointer(&wc))) == 0 {
		panic("RegisterClassW")
	}
	app = create("BlockBlindWindow", "防瞎   ·   Block Blind", 0x00ca0000, 0x80000000, 0, 474, 266, 0, 0)
	label = create("STATIC", "", 0x50000001, 10, 23, 440, 30, app, 0)
	for i, n := range names {
		create("BUTTON", n, 0x50010000, uintptr(18+i*144), 62, 132, 37, app, uintptr(i+1))
	}
	btn = create("BUTTON", "", 0x50010000, 18, 113, 204, 34, app, 4)
	create("BUTTON", "休息推迟 5 分钟", 0x50010000, 234, 113, 204, 34, app, 5)
	create("STATIC", "每 10 分钟眨眼，20 分钟远眺，60 分钟起身。\n最小化后继续提醒，关闭窗口退出。", 0x50000001, 10, 165, 440, 48, app, 0)
	render()
	call("ShowWindow", app, 5)
	call("SetTimer", app, 1, 1000, 0)
	var m message
	for {
		ptr := uintptr(unsafe.Pointer(&m))
		r := call("GetMessageW", ptr, 0, 0, 0)
		if int32(r) <= 0 {
			break
		}
		call("TranslateMessage", ptr)
		call("DispatchMessageW", ptr)
	}
}
