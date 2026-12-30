# Changelog

Release notes, newest first. Each release needs a section headed `## <version>`
(for example `## 1.0.1`) before its tag is pushed: the release workflow shows
that section on the GitHub release and fails if it is missing.

## 1.13.0

Solaris Record now runs in the browser, and Challenges has its own tab.

### What's new
- **Web version.** Use the app at https://solaris-record.kirara-dev.my.id, with a nightly build at https://solaris-record-nightly.kirara-dev.my.id. A button in About switches between the two.
- **Web data stays in your browser.** Each site keeps its own records, separate from the installed app, and a browser may delete them. Export a backup now and then; the app reminds you. The synced backup folder and in-app updates are not available on the web.
- **Challenges tab.** Tower of Adversity, Whimpering Wastes and Endstate Matrix moved out of Explore into their own tab and sidebar group.
- **Floating navigation bar.** On phones, the Material style has a floating bar that names only the selected tab.
- **See-through header.** On phones, the page shows through the header as you scroll.
- **Rolling numbers.** The changed digits of pity and pull counts roll to their new value.
- **Smoother loading.** The guide, challenge and story pages fade in, with no spinner flash on quick loads.
- **Appearance preview.** It shows the real destinations, with a sidebar on wide windows.

### Fixes
- **Small text sizes.** Labels that fit no longer scroll inside buttons and tabs.
- **Accent picker.** The Mornye colors no longer overflow on narrow phones.
- **Update dialog.** Nightly version numbers fit on a phone.

### Notes
- Updated packages.
- The new translations were machine-made and have not been reviewed by native speakers.

## 1.12.0

You can now choose between stable releases and nightly builds.

### What's new
- **Update channel.** About has a *Stable* / *Nightly* choice, and the update check follows it. Nightly builds are made every night from unfinished work, so they may break. Both install over the app and keep your data.
- **Going back to stable.** The app never installs an older build over a newer one, so after switching from nightly to stable you get the next stable release. Export a backup before you switch to nightly.

### Fixes
- **5★ bubbles.** The list is centred instead of sitting against the left edge.

### Notes
- Updated the Android build tools (AGP 9.5.3, Gradle 9.9.4, Kotlin 2.5.0) and packages.
- The new translations were machine-made and have not been reviewed by native speakers.

## 1.11.0

A team builder joins the Explore tab, and the guide shows what to farm.

### What's new
- **Team builder.** Explore has a new Team tool: pick up to four resonators with their weapon, main echo and echo sets, and choose each one's sequence, weapon rank and echo skill level. The skill, weapon and echo texts follow what you pick, and you can keep several teams.
- **Ascension materials.** The guide detail of a resonator or weapon lists what it takes to ascend, as cards with the item name and count. For resonators there are also the materials of the main skills and the total for everything.
- **Weapon rank slider.** A weapon's passive in the guide shows the values of the rank you choose with a slider, instead of `12%/15%/18%/21%/24%`.
- **Bold numbers.** Percentages and seconds in skill, weapon and echo descriptions are bold, over greyer text, in the guide and the team builder.
- **Weapons by type, echo cost.** Weapons are grouped by type, echoes can be sorted newest or oldest first, and each echo shows its cost. The search bar slides in and out.
- **Icons.** The convene tabs show the tide each pull type is paid with, and the Astrite cards show the Astrite icon.
- **Full weapon and echo art.** Their cards show the whole picture with the name below it.

### Fixes
- **Bestiary icons.** The enemy icons never loaded; they do now.

### Notes
- The new translations were machine-made and have not been reviewed by native speakers.

## 1.10.0

A story archive and a bestiary join the Explore tab, and both styles follow the Mornye app more closely.

### What's new
- **Story archive.** Explore has a new Story tool: browse the main quests, companion stories and events by type and chapter, and read the full dialogue with speakers, narration and the replies you could pick. Spoilers can be hidden, and there is a search bar.
- **Bestiary.** A new Bestiary lists every enemy with its class and element, with search and filters, and opens a detail page for each.
- **Material style, like the Mornye app.** Cards, dialogs, sheets, menus, inputs, buttons, chips, tabs, switches and the snack bar share one component theme, the loading and pull-to-refresh indicators are the expressive ones, segmented choices are a connected button group, and the AMOLED theme uses neutral greys.
- **Page transitions and scrolling.** Pages slide in with the platform's own motion (swipe back on iOS and in the Mornye style), and Android lists glide and bounce like the Mornye app.
- **Mornye style details.** Selection haptics, an iOS 26 style confirmation panel, tighter large titles, and a tab bar that folds with a small spring and keeps a compact width on wide screens. The Material bottom bar no longer has a line above it.
- **Appearance.** A live preview of the chosen style, a segmented control for the theme mode, and a Mornye accent picker that resizes to fit.

### Notes
- Updated drift, file_picker and other packages.
- The new translations were machine-made and have not been reviewed by native speakers.

## 1.9.1

The synced folder backup now works on macOS.

### What's new
- **Synced folder backup on macOS.** Pick a folder that Google Drive, OneDrive or Syncthing keeps in sync, and the app keeps backing up to it after each import, also after you quit and reopen it. macOS only lets the app reach a chosen folder while it runs, so the app now remembers the folder with a security-scoped bookmark. If the folder is moved or deleted, the app says it cannot reach it and you pick it again.

### Notes
- The synced folder is available on Android, macOS, Windows and Linux. On iOS use *Share backup* or *Export backup*.

## 1.9.0

Your records can now be backed up to a folder that Google Drive, OneDrive or Syncthing keeps in sync, and iPhones get a download.

### What's new
- **Synced folder backup.** In Data & storage, pick a folder that your cloud service mirrors and the app keeps a backup file in it, after each import or when you tap *Back up now*. *Merge from folder* adds the records from your other devices' backups. Each device writes its own file, so nothing is ever overwritten, and there is no sign-in. Available on Android, Windows and Linux.
- **Share the backup.** *Share backup* sends the backup file through the system share sheet (Drive, a chat, mail...) on Android, iOS and Windows.
- **iOS download.** Releases now include an unsigned IPA (`…-ios-unsigned.ipa`) to install with AltStore, Sideloadly or TrollStore, which sign it with your own Apple ID. It does not check for updates: install each new IPA yourself.

### Fixes
- The glass lens is kept off Windows, where Flutter's shader compiler can crash.

### Notes
- On macOS and iOS the synced folder is not available yet, because the system only keeps access to a chosen folder with a bookmark. Use *Export backup*, and save the file in your Drive folder.
- The Android build uses Android Gradle Plugin 9.5, Gradle 9.6, Kotlin 2.4 and updated packages, and the Mornye icons now come from `cupertino_ui`.
- The new translations were machine-made and have not been reviewed by native speakers.

## 1.8.0

The Mornye style follows the Mornye app more closely (glass, chips, scrolling), and the Guide, Whimpering Wastes and item icons work again after changes at encore.moe.

### What's new
- **Mornye glass, like the Mornye app.** Menus are glass panels with squircle corners, the desktop sidebar is a solid panel, dialogs open with the iOS scrim and a scale-in that keeps the blur, and glass on a plain page only tints. The glass is prepared at launch, so the first sheet or dialog does not stall.
- **The tab bar folds on scroll.** Drag down a page and the bar folds into one capsule showing the selected tab; tap it, return to the top or change tab to bring the bar back. The icons change colour as the selection capsule slides under them.
- **Scrolling.** In the Mornye style lists bounce like on iOS, also on Android (not on a low-end phone), and desktop scrollbars only show on vertical lists.
- **Chips and the segmented control** are drawn like Mornye's: a glass capsule on a page, a flat tonal one in a sheet or dialog, a Material filter chip in the Material style.
- **Glass follows the device.** A low-end Android phone starts without the glass effects and a mid-range one with a plain blur. *Always use glass effects* in Appearance turns the full glass on everywhere, high contrast included, and the clarity slider explains why it is disabled.
- **System font.** On Android, Windows and Linux the Mornye style can use the device's font instead of Inter.
- **Settings pages** use larger corners, and Material sheets and menus open with a spring.

### Fixes
- The echo list in the Guide was empty: encore.moe renamed its list. Japanese and Korean echoes, Japanese, French and Portuguese weapons, and the translated item names came back as a bare list and fell back to English.
- Whimpering Wastes showed no data for any season: encore.moe changed the keys of its answer. Season 0 is listed again, and the enemies of a stage are centered.
- About 40% of the weapon icons and every image of Whimpering Wastes were blank: one of encore.moe's two image servers answers with a web page for them. The app now asks the other one when that happens.
- The glass lens of the held tab no longer shows the page through the bar sharp and untinted.
- Tapping a row in a sheet (for example the season picker) shows its ink again, and no longer logs a warning.

### Notes
- Endstate Matrix cannot load a season at the moment: encore.moe's server answers every season with an error. It works again when they fix it.
- Season lists of Tower of Adversity and Whimpering Wastes no longer carry dates, so the app opens the latest season instead of the one running now.
- Characters and weapons have no Indonesian, Russian or Vietnamese names at encore.moe, so the Guide shows the English ones.
- The glass effects use liquid_glass_easy 5.2.0.
- The new translations were machine-made and have not been reviewed by native speakers.

## 1.7.1

The Mornye style now draws its glass the way the Mornye app does, with glass messages, an iOS text scale and a fix for the tab bar on Android.

### What's new
- **Mornye glass.** Bars, sheets and dialogs use the Mornye tint, blur, refraction and rim light. Sheets and dialogs are a little more opaque than bars, and the clarity setting thins the tint the same way.
- **Glass messages.** In the Mornye style, messages such as "Copied" or "Image saved" appear as a floating glass panel instead of a plain bar.
- **Tab bar.** The selected tab's capsule is glass and only swells slightly when you hold it.
- **iOS text scale.** Text in the Mornye style follows iOS sizes (17 body, 15 secondary, 13 small).
- **Settings.** The top-level settings rows show only their title in Mornye, and row dividers use the full separator colour.

### Fixes
- White speckles along the rim of the tab bar on some Android phones.

### Notes
- Glass needs shader support. Without it, or with *Blur* turned off in Appearance, surfaces fall back to a frosted or plain look.

## 1.7.0

Enemy details, echoes grouped by sonata with their skill numbers, a repair for old records and the Mornye look carried through the whole app.

### What's new
- **Enemy details.** Tap an enemy in the Tower of Adversity or Whimpering Wastes to open its page: art, class, element, description and base stats, with a level slider from 1 to 120 that scales the stats.
- **Echoes by sonata.** The echo list in the Guide is grouped by sonata effect, like on encore.moe, and an echo with several effects is listed under each of them.
- **Echo skill.** The echo detail shows the skill icon and a level slider (1 to 5) that moves the skill text, and a *Damage info* section with the rate, resonance and concerto energy, hardness, toughness and off-tune of each hit.
- **Repair records.** Records imported without an item id, which a WuWa Tracker export can leave out, have no icon and no details. A warning icon in the top bar of the Overview and Convene screens offers to repair them, and *Data & storage* has a *Repair records* item too. It looks the item up by name on encore.moe and only fills in what is missing: it never replaces or deletes a record.
- **Mornye everywhere.** Cards, chips, badges, the update dialog and the share card are flat in the Mornye style, and buttons, sliders and the loading indicator switch to their iOS look.
- **Connected setting rows.** In the Material style, the rows of a settings group are separate tiles with small gaps instead of one card with dividers, as in Mornye. Rows are tighter on desktop.
- **Guide details** keep a comfortable reading width on wide windows, and a failed or empty page still offers the link to encore.moe.

### Fixes
- The echo list no longer shows the same echo several times. The source also lists unfinished copies of real echoes that carry another echo's skill text; they are hidden.
- Loading, empty and error messages on wide screens are centered in the area beside the sidebar instead of the whole window.

### Notes
- Enemy stats on the detail page come from encore.moe and follow its level formula. They can differ from the numbers on the challenge screens, because Whimpering Wastes scales its enemies its own way. Endstate Matrix bosses are not in encore.moe's enemy list, so they have no page.
- For about one echo in ten the skill text cannot be rewritten for a lower level and stays at level 5, while the *Damage info* numbers still follow the slider.
- The glass effects use liquid_glass_easy 5.1.0.
- The new translations were machine-made and have not been reviewed by native speakers. The *Damage info* column names (hardness, toughness, off-tune) in Indonesian, Japanese and Chinese are best guesses.

## 1.6.0

More to read from your pulls: 50/50 win rate and streaks, a pity distribution chart and a fresher look for the stat cards.

### What's new
- **50/50 win rate and streaks.** The 50/50 card on the Featured Resonator banner now shows your win rate, your longest win and loss streaks and a badge for the streak you are on. Guaranteed pulls do not break a streak.
- **Pity analysis.** A bar chart of how many pulls your 5★ took (1-10, 11-20 and so on), the Astrite you have spent, and the most pulls you could still need for the next 5★ (or the featured one on banners with a 50/50).
- **Overview timeline.** The 5★ timeline in the overview can be switched between horizontal and vertical, like on each pull type.
- **Fresher cards.** The stat cards and the distribution chart have a soft tint of their accent colour, and the pity and 5★ bars in the overview are rounded and animated.
- **Readable numbers.** Large numbers are grouped by your app language, for example 10.000 in Indonesian and 10,000 in English.

### Fixes
- Removed deprecated file picker arguments when saving backups, logs and images.

### Notes
- The new translations were machine-made and have not been reviewed by native speakers.

## 1.5.1

A tidier import dialog, running text for long labels, and a small fix on wide screens.

### What's new
- **Import dialog.** It now has two modes. *From link* lists only the ways that give you a convene link, with the platform picked in a segmented control and the method as chips. *From file* takes a Solaris Record backup or a WuWa Tracker export.
- **Long labels slide.** Long labels in segmented controls, such as the Tower of Adversity seasons, now run back and forth instead of being cut with an ellipsis. Short ones stay centered.

### Fixes
- Opening an item from your history on a wide screen keeps the sidebar.

### Notes
- Client.log files and iOS exports can't be read by the app. Upload them on WuWa Tracker, choose *Export Pull History*, then import that JSON file with *From file*.
- The new translations were machine-made and have not been reviewed by native speakers.

## 1.5.0

A new Explore tab with a guide to resonators, weapons and echoes, redeem codes and the game's recurring challenge modes.

### What's new
- **Explore tab.** A new tab between Convene and Settings. On wide screens it is a collapsible *Explore* group in the sidebar instead.
- **Guide.** Browse every resonator, weapon and echo as cards. Search by name, filter by element, weapon, sonata or rarity, and open a full detail screen with skills, resonance chain, profile and outfit gallery. Tapping a pull in your history or on a 5★ card now opens this screen instead of a dialog.
- **Redeem codes.** A list of Wuthering Waves codes with a copy button. Codes that no longer work are listed separately, and the list still shows offline.
- **Tower of Adversity, Whimpering Wastes and Endstate Matrix.** Pick a season (the one running now opens first) and read its buffs, objectives, enemies and their stats, tokens, score targets, bosses and character buffs. The data comes from encore.moe.
- **Wide screens.** The pull types and the Explore tools are folded in the sidebar until you open them, and the tool screens no longer show a back arrow there.

### Notes
- The guide and the challenge modes read community data from encore.moe, an unofficial source, and need a connection the first time. Opened pages are cached on this device.
- The new translations were machine-made and have not been reviewed by native speakers.
- Some game names and terms in Japanese and Chinese (the mode names, *Tokens*, *Escalation*) are best guesses.

## 1.4.0

A second look for the app, Mornye, and notifications while an update downloads on Android.

### What's new
- **Mornye style (Beta).** Pick it under *Appearance → Style*. It uses iOS-style grouped colors and icons, with glass for the tab bar, sidebar, sheets and dialogs. Choose an accent color, how clear the glass is, and whether glass surfaces get an outline. Material 3 stays the default and looks the same as before.
- **Update notifications on Android.** While an update downloads, a notification shows the progress and keeps the download going when the screen turns off. When it is done, a notification with a sound says the update is ready, and tapping it starts the installer. A failed download gets a notification too. Once the app has been updated the notification goes away by itself.

### Notes
- Android 13 and newer asks for permission to show notifications the first time you download an update. The update still installs if you say no.
- "Blurred navigation" also controls the glass in Mornye: turn it off on slower devices.
- The new translations were machine-made and have not been reviewed by native speakers.
- **An iOS version is planned** for an upcoming release. It will be an unsigned build that you install yourself with a sideloading tool. It is not part of this release.

## 1.3.2

Fixes importing a backup on some devices, and centers a few images and screens on wide layouts.

### Fixes
- Importing a backup could fail with "duplicate column name" when the database had already been upgraded. Database upgrades now skip columns that already exist.
- The "No account yet" screen is now centered in the area beside the side rail on desktop, not on the whole window.
- Weapon artwork is shifted toward the center in the item info dialog and on 5★ cards, instead of sitting at the right edge.

## 1.3.1

Fixes the Android release build crashing at startup.

### Fixes
- On Android, version 1.3.0 could crash right after launch and never show the app. Saved settings are read again as in 1.2.1.

## 1.3.0

You can share your pulls as an image, drag your accounts into the order you like, see 5★ pulls as artwork cards, and use the app in Japanese and Chinese.

### What's new
- **Share as an image.** The share button in the stats header makes a picture of the overview or of one pull type, with the totals, rarity and item type charts, a 5★ timeline and the list of your 5★. Pick a dark or light look, and choose whether the full UID is shown (it follows *Mask UID* until you change it). Phones open the share sheet; on desktop a save dialog opens in your Downloads folder.
- **Reorder accounts.** Drag the handle on an account in *Accounts* to change the order, also in the account switcher. Accounts without an alias keep their "Account N" name.
- **5★ cards.** The 5★ overview can show each pull as a card with the item's convene artwork and outfit behind its pull count, name and time. It is the default; switch back to bubbles with the button above the list.
- **More languages.** Japanese, Simplified Chinese and Traditional Chinese join English and Indonesian. Pick one under *Appearance → Language*.

### Fixes
- The language pickers and the account menus are now centered over the content on desktop, like the pull detail, instead of covering the whole window with an off-center list.

### Notes
- The new translations were machine-made and have not been reviewed by native speakers; the pull type names in particular may differ from the game's. Corrections are welcome as issues.

## 1.2.1

Dialogs on desktop now sit in the middle of the content, and the update dialog buttons have their labels back.

### Fixes
- On desktop, the pull detail and item info dialogs are centered over the content area instead of the whole window. The pull detail is a dialog on wider windows and stays a bottom sheet on phones.
- The horizontal 5★ timeline no longer starts with a wide empty gap on desktop.
- The Skip, Later and Cancel buttons in the update dialog showed no text.

## 1.2.0

Importing is easier to get into, the navigation is translucent, dynamic color follows your wallpaper more faithfully, and there is a log viewer for bug reports.

### What's new
- **Guides for getting your link.** The import dialog now has a guide per platform (Windows, Android, iOS, macOS, Linux) with the ways WuWa Tracker documents, including copyable commands for Windows, macOS and Linux. A second guide explains where to get a backup file or a WuWa Tracker export to import.
- **Fewer steps to import.** If a convene link is on your clipboard, the import dialog fills it in. On Android you can also share a link to Solaris Record from another app.
- **What's new after an update.** The first launch of a new version shows its release notes once. The app can also show short notices from the developer, for example when the game's API changes. Switch them off under *Settings → About*.
- **Log viewer.** *Settings → Data & storage → View logs* lists this session's log with search and a severity filter, and a *Detailed logging* switch records more for bug reports. *About* links to the issue tracker.
- **Look and feel.** The bottom bar and the sidebar are translucent with a blur (switch it off under *Appearance* on slower devices). Dynamic color now uses your wallpaper palette as it is, instead of one re-derived from a single color. Item info and the pull detail sheet take their accent color from the item's icon. Buttons, chips and switches share one style, and settings groups drop their animations when the system asks for less motion.
- **macOS disk image.** macOS downloads now come as a `.dmg` with a shortcut to Applications. The zip is still published.

### Fixes
- AMOLED mode now blackens the buttons and cards that were still grey.

### Notes for macOS
The app is not signed. Drag it to Applications, then run `xattr -dr com.apple.quarantine "/Applications/Solaris Record.app"`. On macOS 15 and later, right-click → *Open* no longer works; use *System Settings → Privacy & Security → Open Anyway*.

## 1.1.0

Solaris Record can now tell you when a new version is out and, on Android, install it for you.

### What's new
- Update checks: the app looks at the latest GitHub release when it opens (at most twice a day) and offers it in a dialog with the release notes. Switch it off, or check by hand, under *Settings → About → Updates*.
- On Android the update is downloaded in the app, checked against the release's SHA-256 and handed to the system installer. Android asks once to allow installs from Solaris Record. On Windows, macOS and Linux the download opens in your browser.
- You can skip a version and the app stops offering it until a newer one comes out.
- The pull detail sheet is taller, so the *Item info* button no longer hides in the scroll area.
- "1 pull" is no longer written "1 pulls".

### Updating from 1.0.0
Version 1.0.0 has no update check, so install this one by hand (download it from this page). From here on the app can update itself.

## 1.0.0

**Solaris Record** is an open-source convene (gacha) tracker for Wuthering Waves for Android, Windows, macOS and Linux. It keeps your pull history on your device and shows pity, 5★/4★ results, 50/50 and statistics across multiple accounts. This is the first public release.

### How it works
Open *Convene → Convene History* in the game, copy the page's URL, paste it into the app and tap **Update records**. Records are merged into your local database and never deleted, so older history survives even after the game stops returning it. The link expires after roughly 10 to 20 minutes.

### Tracking
- Multiple accounts by UID, with aliases (default "Account N") and an option to mask UIDs everywhere.
- All 12 convene types: Featured, Standard, Beginner, Beginner's Choice, New Voyage, Collab and Reverb, for Resonators and Weapons.
- Quick updates: the last working link is remembered per account.

### Analysis
- Pity for 5★ and 4★ with the pulls left until it is guaranteed, averages, and a 50/50 record for the featured Resonator banner.
- 5★ timelines per pull type and across all of them, colored by luck, horizontal or vertical.
- Overview with rarity and item type charts, 5★ per pull type, and the current pity of each pull type.
- History with search, rarity and type filters, multi-column sort, pull numbers and per-pull pity.

### Item info
- Details for Resonators and Weapons (skills, effects, base stats by level) with a gallery of icon, outfit and convene art that you can zoom and save.
- Data language: show item names in another language without changing your stored records.

### Data and privacy
- Everything stays on your device. JSON backup and restore, and import from a WuWa Tracker export (`wuwatracker-pulls.json`). Imports only add records and never overwrite existing ones.
- Exportable debug log with UIDs and links masked.

### Look and feel
- Material 3 with dynamic color, accent colors and an AMOLED dark mode. English and Indonesian.

### Known limitations
- The game only returns a limited window of recent history (roughly the last six months in testing), so export a backup now and then.
- Collab and Reverb pulls were checked against real data. The New Voyage and Reverb Weapon pull types are in the app but were empty on the account used for testing, so they are not verified, and neither is the Beginner pity limit of 50.
- The 50/50 record relies on a built-in list of the standard 5★ Resonators, so it needs an update when a new standard Resonator appears.
- encore.moe has no Indonesian item names yet, so that data language falls back to English.
- Windows and macOS builds are not code-signed. There is no iOS or web build.
