# Onboard Crash Fix on Ubuntu 24.04 ARM64 (Python 3.12)

On Ubuntu 24.04, `onboard` hits two issues on ARM64 tablets:

1. **Segfault when `gir1.2-atspi-2.0` is installed:**
   ```bash
   sudo apt remove -y gir1.2-atspi-2.0
   ```
   Launch with `GDK_BACKEND=x11 onboard` and set `input-event-source='GTK'`.

2. **`SystemError: argument 1 (impossible<bad format char>)` on every keypress** in `/usr/lib/python3/dist-packages/Onboard/Keyboard.py` line 189:
   ```bash
   sudo python3 -c '
   p = "/usr/lib/python3/dist-packages/Onboard/Keyboard.py"
   s = open(p).read()
   old = "keysym = self._vk.keysym_from_unicode(char)"
   new = "from gi.repository import Gdk as _Gdk; keysym = _Gdk.unicode_to_keyval(ord(char))"
   assert old in s
   open(p, "w").write(s.replace(old, new))
   print("PATCHED OK")
   '
   ```
