# Calendar & Prayer Time Widgets

Three simple desktop widgets for macOS: prayer times for cities worldwide, a clock and a calendar.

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

- **Prayer Times:** a countdown to the next prayer, plus today's times. It turns red in the last 30 minutes, or whenever you choose.
- **Clock:** the day, date and time.
- **Calendar:** the current month with today highlighted.

## Use

- **Move:** drag a widget anywhere on the desktop. It remembers its place.
- **Show or hide:** click the calendar icon in the menu bar, or right-click a widget.
- **Settings and Launch at Login:** in the same menu.

If you can't find the menu bar icon, open the app again. It shows Settings and brings back the widgets if they were all hidden.

## Prayer times

<p align="center">
  <img src="docs/settings.png" width="500" alt="The settings window with city, calculation method and today's times">
</p>

On first launch the app picks a large city in your Mac's time zone. Open **Settings** to check it:

- **City:** search about 65,000 cities and towns, in English and often in Arabic. Times use the city's own time zone.
- **Method:** chosen by country, or pick one yourself: Muslim World League, Egyptian, Umm al-Qura, Karachi, ISNA, Moonsighting Committee, Diyanet (approximate), Tehran, Dubai, Kuwait, Qatar, Singapore, Malaysia, Indonesia or custom angles.
- **Asr:** standard or Hanafi.
- **Far from the equator:** how to set Fajr and Isha where nights are very short.
- **Adjustments:** add or remove minutes from each time.
- **Sound:** an optional soft wooden sound at each prayer time. It's off until you turn it on.

Everything is calculated on your Mac, with no internet connection or location permission. Calculated times can differ from local timetables by a few minutes, so compare them with your mosque and adjust if needed.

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

## Credits

Prayer times are calculated by [Adhan](https://github.com/batoulapps/adhan-swift) (MIT). City data is from [GeoNames](https://www.geonames.org) (CC BY 4.0). See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## Licence

[MIT](LICENSE)
