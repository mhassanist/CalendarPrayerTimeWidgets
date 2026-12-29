# Calendar & Prayer Time Widgets

Three simple desktop widgets for macOS: prayer times for Egypt, a clock and a calendar.

<p align="center">
  <img src="docs/widgets.png" width="390" alt="The prayer times, clock and calendar widgets">
</p>

## Install

Paste this into Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/mhassanist/CalendarPrayerTimeWidgets/main/install.sh | bash
```

It downloads the latest release to `~/Applications` and opens it. Run it again to update. Your settings are kept.

Needs macOS 14 or later, on Apple silicon or Intel.

## Widgets

- **Prayer Times:** a countdown to the next prayer, plus today's times. It turns red in the last 30 minutes.
- **Clock:** the day, date and time.
- **Calendar:** the current month with today highlighted.

## Use

- **Move:** drag a widget anywhere on the desktop. It remembers its place.
- **Show or hide:** click the calendar icon in the menu bar, or right-click a widget.
- **City and Launch at Login:** in the same menu.

If every widget is hidden and you can't find the icon, open the app again to bring them back.

## Prayer times

Times are calculated on your Mac, with no internet connection needed. They use the Egyptian General Authority of Survey method: Fajr 19.5°, Isha 17.5° and standard (Shafi'i) Asr. They are always shown in Cairo time.

Cities: Cairo, Giza, Alexandria, Port Said, Suez, Mansoura, Tanta, Ismailia, Asyut, Luxor, Aswan, Hurghada and Sharm El Sheikh.

## Build from source

Needs Xcode 16 or later.

```bash
git clone https://github.com/mhassanist/CalendarPrayerTimeWidgets.git
cd CalendarPrayerTimeWidgets
swift test
./build.sh --install
```

## Uninstall

Turn off **Launch at Login** and choose **Quit** in the menu, then delete `CalendarPrayerWidgets.app` from the `Applications` folder in your home folder.
