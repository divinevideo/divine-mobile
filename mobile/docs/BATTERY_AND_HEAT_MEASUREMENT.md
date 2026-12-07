# Measuring battery and heat cost on real devices

How to get before/after numbers for a change that should make the app cheaper to run: less current, fewer frames, less GPU or CPU work, a cooler phone. Every change in the heat epic (#11763) and the idle-drain epic (#11588) shows numbers measured this way.

## Method

- **One device, one session, one brightness.** Absolute current depends heavily on screen brightness: on a Galaxy S26 the feed drew ~293 mA at brightness 59 and 520–550 mA at brightness 136. Compare only runs from the same session.
- **Profile or release builds** of both sides, built from the same base: `main` at a commit, and the change on top of that commit. Debug builds run Dart in JIT mode and cost far more CPU.
- **Alternate the runs**: before, after, before, after. Start each run at a similar temperature, since a warm phone throttles.
- **Same scenario and content**: the same profile, draft or feed position. Let the screen settle, then measure at least 60 s. Drive taps and swipes with `adb shell input` so every run repeats them exactly, and leave the phone alone during idle windows.
- **Confirm the scenario state** with a screenshot at the start and end of every window. A run can look cheap because playback never started. The feed also pauses itself after ten unattended plays (#11615), so a long feed window ends paused unless something swipes.
- **Measure a quiet reference** in the same session, such as the home screen or a static app screen. On the S26 at brightness 59 a quiet screen drew 160–180 mA. Measuring a comparable app the same way shows what is normal for a screen.
- **Report** device, OS version, brightness, window length, the build commits, and whether the phone was on battery. #11800 and #11808 are examples.

## Android

### Connect without charging

On a cable the phone charges, so the battery current shows the charger instead of the app. Measure current over wireless debugging with the cable unplugged. Frames, GPU and CPU are fine over a cable.

```bash
adb pair <ip>:<pairing-port>   # once; code from Developer options > Wireless debugging
adb connect <ip>:<port>
adb devices -l                 # the serial is ip:port or adb-<serial>-…._adb-tls-connect._tcp
export ANDROID_SERIAL=<serial from adb devices>
adb shell dumpsys battery | grep powered   # all false
```

The port changes when wireless debugging restarts. `adb mdns services` lists the current one.

Fix the brightness for the session, and switch auto-brightness back on afterwards:

```bash
adb shell settings put system screen_brightness_mode 0
adb shell settings put system screen_brightness 100
```

### What to read

| Metric | Source | Notes |
|---|---|---|
| Battery current | `service call batteryproperties 1 i32 2` | `BATTERY_PROPERTY_CURRENT_NOW` in µA, negative while discharging. `dumpsys battery` reports a stale `current now` that updates only about every 30 s, and `/sys/class/power_supply/battery/current_now` needs root. |
| Temperatures | `dumpsys thermalservice` | `Thermal Status` (0 = not throttled) and the HAL temperatures; the S26 reports `SKIN`, `AP` and `BAT`. |
| GPU load | `/sys/kernel/gpu/gpu_busy` | Percent busy. This is the Exynos path; other chips expose GPU load elsewhere or not at all. |
| Display rate | `dumpsys display` | `mActiveRenderFrameRate`: 120 means the panel runs at its high rate. |
| Frames | `dumpsys SurfaceFlinger --timestats` | Composed frames and frames per layer. Enable and clear it at the start of every window, because it can switch itself off, and dump it at the end. |
| CPU | `/proc/stat`, `/proc/<pid>/stat`, `/proc/<pid>/task/*/stat` | Fields 14 + 15 (user + system time) in ticks of 1/100 s. Per thread it shows which Flutter thread does the work (`1.ui`, `1.raster`). |

### Sample on the phone

Wireless adb drops for a few seconds now and then. Run the sampler on the phone so a drop cannot cut a run, and pull the log afterwards. The sampler costs the same in every run, so it does not skew a comparison.

```sh
#!/system/bin/sh
# power_sampler.sh: appends one line per sample to $1.
OUT=${1:-/data/local/tmp/power.log}
PKG=${2:-co.openvine.app}
while true; do
  T=$(date +%s)
  I=$(service call batteryproperties 1 i32 2 | awk 'NR==2 {print $5}')
  TEMP=$(dumpsys thermalservice | sed -n '/Current temperatures from HAL/,/Current cooling/p' \
    | grep -oE "mValue=[0-9.]+, mType=[0-9]+, mName=[A-Z]+" | awk -F'[=,]' '{printf "%s=%s ", $6, $2}')
  GPU=$(cat /sys/kernel/gpu/gpu_busy)
  RATE=$(dumpsys display | grep -m1 mActiveRenderFrameRate | awk -F= '{print $2}')
  P=$(pidof $PKG)
  if [ -n "$P" ]; then CPU=$(awk '{print $14+$15}' /proc/$P/stat); else CPU=0; fi
  FOCUS=$(dumpsys window | grep -m1 mCurrentFocus)
  echo "$T|$I|$TEMP|$GPU|$RATE|$CPU|$FOCUS" >> "$OUT"
  sleep 1
done
```

```bash
adb push power_sampler.sh /data/local/tmp/
adb shell 'nohup sh /data/local/tmp/power_sampler.sh > /dev/null 2>&1 &'
# ... run all windows ...
adb shell pkill -f power_sampler
adb pull /data/local/tmp/power.log
```

The current is the fourth hex word on the first data line of the `service call` reply: the low 32 bits of the value. Read it as a signed 32-bit integer and negate it for the discharge current in mA:

```python
def discharge_ma(word):  # e.g. 'fffb8a40'
    value = int(word, 16)
    if value >= 2**31:
        value -= 2**32
    return -value / 1000
```

### One window

```bash
adb shell date +%s                                            # window start
adb shell 'dumpsys SurfaceFlinger --timestats -enable -clear'
adb exec-out screencap -p > profile_main_start.png
# ... scenario, at least 60 s ...
adb shell 'dumpsys SurfaceFlinger --timestats -dump' > profile_main_timestats.txt
adb exec-out screencap -p > profile_main_end.png
adb shell date +%s                                            # window end
```

For a CPU split per thread, save `/proc/<pid>/task/*/stat` at the start and end of the window and diff the ticks.

Then, per window:

- **Current:** mean of the samples between the start and end time.
- **Frames:** the dump's global `totalFrames` divided by `statsEnd` − `statsStart` (seconds) gives composed frames per second. The app's own layer has its own `totalFrames`. Its `present2present histogram` shows where frames come from: a clean 30 fps source has gaps around 33 ms, and 8 ms gaps next to 33 ms ones mean a second source out of phase with it.
- **CPU:** the tick difference / 100 / window seconds gives cores.
- **GPU, display rate, temperature:** mean, or first and last value, of the samples in the window.
- **Focus:** every sample in the window should show the app. A different focus means a dialog or another app got in the way.

## iOS

Instruments records over the cable; wireless recordings broke off after a few seconds. The phone charges on the cable, so compare Energy Impact, frames and CPU, not battery level.

The Xcode must support the phone's iOS version: Xcode 26.6 could not record an iOS 27 phone, Xcode 27.2 can. Unlock the phone and install the build to measure.

```bash
xcrun xctrace list devices    # the phone's UDID
xcrun xctrace record --template "Power Profiler" \
  --instrument "Activity Monitor" --instrument "Display" --instrument "Thermal State" \
  --device <UDID> --time-limit 10m --output main.trace \
  --launch -- co.openvine.app
```

The Power Profiler template cannot attach to a running app, so `--launch` starts it. One trace can hold several windows: note `date +%s` at the start and end of each, and subtract the trace's `<start-date>` from `xcrun xctrace export --input main.trace --toc`.

Confirm the state with screenshots, for example two 1.5 s apart: identical images mean nothing on screen moves, so playback stopped or never started.

```bash
xcrun devicectl device capture screenshot --device <UDID> --destination shot.png
```

Export each table and filter on the app's process (`Runner`):

```bash
xcrun xctrace export --input main.trace \
  --xpath '/trace-toc/run[@number="1"]/data/table[@schema="ProcessSubsystemPowerImpact"]'
```

| Table | Notes |
|---|---|
| `ProcessSubsystemPowerImpact` | Energy Impact per process, split into CPU, GPU, display and networking. Sum the app's rows over a window and divide by its length. |
| `displayed-surfaces-per-second` | Surfaces shown per second: 0 on a static screen, ~30 while a 30 fps video plays, and 60 on a 60 Hz iPhone when the app redraws on every refresh. |
| `sysmon-process` | App CPU % and physical memory footprint. |
| `device-thermal-state-intervals` | Thermal state: Nominal, Fair, Serious or Critical. |

## Examples

- #11800: an idle supporter profile, 95 s per build on a Galaxy S26 on battery. Frames per second went from 120 to 49.8, current from 438 to 326 mA.
- #11808: editor playback. Its current came from `dumpsys battery`, which updates only about every 30 s, so its mA values are rough. The frame and GPU numbers are not affected.
