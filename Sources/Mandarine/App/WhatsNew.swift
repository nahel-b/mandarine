import SwiftUI
import AppKit

/// Les nouveautés de chaque version, affichées une fois après une mise à jour (et depuis le menu de la barre de menus).
struct WhatsNewItem { let symbol: String; let title: String; let text: String }
struct WhatsNewRelease { let version: String; let headline: String; let items: [WhatsNewItem] }

enum WhatsNew {
    /// À compléter à chaque version (la plus récente d'abord) : c'est ce que voit l'utilisateur après la mise à jour.
    static var releases: [WhatsNewRelease] { [
        WhatsNewRelease(version: "1.22.0", headline: L("Photos the right way up"), items: [
            WhatsNewItem(symbol: "arrow.up.square", title: L("Turn photos the right way up"),
                         text: L("Sideways or upside down? Drop your photos on the wheel, hover TRANSFORM and pick UPRIGHT. An AI model on your Mac suggests the right direction: check before and after, then confirm. Nothing is re-encoded. The model (81 MB) is downloaded once, the first time.")),
            WhatsNewItem(symbol: "film.stack", title: L("Export down to RF 0"),
                         text: L("The quality slider of the video export now goes down to RF 0: lossless in H.264. The files are huge, and some players or devices can't read lossless H.264.")),
        ]),
        WhatsNewRelease(version: "1.21.0", headline: L("Fix your photo dates"), items: [
            WhatsNewItem(symbol: "calendar.badge.clock", title: L("Shift many dates at once"),
                         text: L("Camera clock wrong, or time zone forgotten? Drop your photos on the wheel, hover METADATA and pick DATES. Move them all by days, hours and minutes, or give the real date of one photo and the others follow. The picture is not re-encoded, and your originals are kept unless you choose to replace them.")),
        ]),
        WhatsNewRelease(version: "1.20.0", headline: L("DVD camcorder, better"), items: [
            WhatsNewItem(symbol: "film", title: L("Your choice of interlacing"),
                         text: L("For camcorder videos, choose in Settings → Conversion: deinterlace to 25 / 30 or 50 / 60 frames per second, or keep the video interlaced (MP4, MKV, ProRes). The same choice is offered when the disc is read-only.")),
            WhatsNewItem(symbol: "waveform", title: L("Sound and picture stay together"),
                         text: L("After a short shot, a video from a DVD camcorder could freeze for a few seconds and the sound fall out of step. Each restart of the camcorder clock is now handled, and the progress bar knows the real length.")),
        ]),
        WhatsNewRelease(version: "1.19.0", headline: L("Camcorder DVDs"), items: [
            WhatsNewItem(symbol: "opticaldisc", title: L("VOB to MOV, best quality"),
                         text: L("Videos from a DVD camcorder (VOB) are now recognized. The PRORES petal makes a near-lossless .mov, deinterlaced and with the right 16:9 shape. Drop all the VTS_01_*.VOB parts together and they are joined into one video. If the disc is read-only, you choose where to save. An option keeps every field for 60 frames per second (Settings → Conversion).")),
        ]),
        WhatsNewRelease(version: "1.18.0", headline: L("The shelf takes everything"), items: [
            WhatsNewItem(symbol: "tray.and.arrow.down", title: L("Same drops as the wheel"),
                         text: L("The shelf now accepts what the wheel accepts: the screenshot thumbnail at the bottom of the screen, photos and attachments, folders, and files with any odd extension.")),
        ]),
        WhatsNewRelease(version: "1.17.0", headline: L("Calendar on the shelf"), items: [
            WhatsNewItem(symbol: "calendar", title: L("Events and reminders"),
                         text: L("In the Wii style, a small calendar button next to the trash opens a page with your next events (all your calendars, in date order) and your reminders on a paper note. With an empty shelf it opens by itself. Scroll each column; tick a reminder to finish it. Choose which calendars to show in Settings → Shelf.")),
            WhatsNewItem(symbol: "macbook", title: L("Fits your notch"),
                         text: L("The shelf now uses the real size of your notch, and all shelf options have their own tab in Settings.")),
        ]),
        WhatsNewRelease(version: "1.16.0", headline: L("Paste on the shelf"), items: [
            WhatsNewItem(symbol: "doc.on.clipboard", title: L("⌘V on the shelf"),
                         text: L("With the shelf open, press ⌘V to put what you copied on it: files, folders, links, images or text.")),
            WhatsNewItem(symbol: "link", title: L("Links stay links"),
                         text: L("A link dragged from the shelf (or a text that is just a web address) onto the wheel now offers the download tools instead of translation.")),
        ]),
        WhatsNewRelease(version: "1.15.1", headline: L("Installer fix"), items: [
            WhatsNewItem(symbol: "arrow.down.app", title: L("Opens after download"),
                         text: L("The app downloaded from GitHub could be reported as damaged by macOS. Its signature is now valid, so it opens normally.")),
        ]),
        WhatsNewRelease(version: "1.15.0", headline: L("Keys and reordering"), items: [
            WhatsNewItem(symbol: "keyboard", title: L("Keyboard on the shelf"),
                         text: L("Click the shelf, then press Delete to remove the selection, Esc to deselect, Space for a Quick Look preview, ⌘A to select everything.")),
            WhatsNewItem(symbol: "arrow.left.arrow.right", title: L("Reorder by dragging"),
                         text: L("Drop an item on another spot of the shelf and it slides into place. Pinned items stay in front.")),
        ]),
        WhatsNewRelease(version: "1.14.0", headline: L("A fuller shelf"), items: [
            WhatsNewItem(symbol: "pin", title: L("Pin, preview, open"),
                         text: L("The shelf shows real previews of images, videos and PDFs, and takes folders too (only their location is kept, nothing is copied). Pin an item — right-click, or the new Add / Pin petals under Float in the ⌃ wheel — and it stays when you drag it out. Double-click opens it. Too many items? A blue arrow turns the page, with a smooth slide.")),
            WhatsNewItem(symbol: "arrow.uturn.left", title: L("Results come back"),
                         text: L("Apply a tool to an item from the shelf and the result lands on the shelf too. “Show” on a notification opens the shelf. Drag onto the eye or the trash to locate or remove; hold ⌥ while dragging out to move instead of copy. ⌘A selects everything.")),
        ]),
        WhatsNewRelease(version: "1.13.0", headline: L("A shelf under the notch"), items: [
            WhatsNewItem(symbol: "tray.full", title: L("Keep things at hand"),
                         text: L("Drop files, links or text on the notch: they stay in a shelf that opens when you point at it. Drag them out again — onto a folder, an app, or the wheel, where you apply any tool. Click to select, ⇧-click for a range, right-click to locate or remove. Two looks: Petals (a transparent half-wheel) and Channels (a CRT screen with the Wii menu bar). Settings → Appearance.")),
            WhatsNewItem(symbol: "crop", title: L("Crop with a bigger frame"),
                         text: L("In Crop Image, type a bigger width or height to add room around the photo, filled with a color or left transparent.")),
        ]),
        WhatsNewRelease(version: "1.12.0", headline: L("People in Face Select"), items: [
            WhatsNewItem(symbol: "person.2", title: L("Save the people you look for"),
                         text: L("In Settings → People, create people and add a few photos of each. Face Select then recognizes them among your photos and shows them first, with their name and a checkbox. You can also right-click an unknown face to save it as a person. Only a small fingerprint of each face stays on your Mac.")),
        ]),
        WhatsNewRelease(version: "1.11.1", headline: L("Whisper fixes"), items: [
            WhatsNewItem(symbol: "waveform", title: L("No more repeated sentences"),
                         text: L("With Whisper, silent parts of a recording no longer fill up with the same sentence repeated again and again. Choosing “Detect automatically” now works too.")),
        ]),
        WhatsNewRelease(version: "1.11.0", headline: L("Whisper and a clearer TV"), items: [
            WhatsNewItem(symbol: "waveform.badge.mic", title: L("Transcribe with Whisper"),
                         text: L("Transcribe can now use Whisper, a more accurate speech recognition that runs entirely on your Mac, with better punctuation and automatic language detection. It needs a one-time download of a 570 MB model: pick Whisper in the tool, or go to Settings → Engines. Apple's recognition stays the default.")),
            WhatsNewItem(symbol: "tv", title: L("A see-through TV"),
                         text: L("The Wii-style TV has a new transparent shell: the apps behind it show through the plastic.")),
        ]),
        WhatsNewRelease(version: "1.10.0", headline: L("Wii in a TV"), items: [
            WhatsNewItem(symbol: "tv", title: L("The Wii screen in a TV"),
                         text: L("In the Wii style, the menu and every tool now appear inside an old see-through TV, with the screen fitted exactly to the glass. The TV keeps the same size: a big tool is scaled down to fit. Turn it off in Settings → Appearance to get the screen alone.")),
        ]),
        WhatsNewRelease(version: "1.9.2", headline: L("Screenshots and progress"), items: [
            WhatsNewItem(symbol: "camera.viewfinder", title: L("Drag a screenshot thumbnail"),
                         text: L("The thumbnail that appears right after a screenshot can now be dragged onto the wheel. It used to give a black image or “Unable to decode”.")),
            WhatsNewItem(symbol: "gauge.with.dots.needle.67percent", title: L("Steady transcription progress"),
                         text: L("The Transcribe progress bar no longer goes up and down after each sentence.")),
        ]),
        WhatsNewRelease(version: "1.9.1", headline: L("Full transcriptions"), items: [
            WhatsNewItem(symbol: "text.bubble", title: L("Every sentence is kept"),
                         text: L("Transcribe now keeps the whole recording, not just the last sentence after a pause. The text also gets paragraphs and cleaner punctuation.")),
        ]),
        WhatsNewRelease(version: "1.9.0", headline: L("Transcribe speech"), items: [
            WhatsNewItem(symbol: "text.bubble", title: L("Transcribe"),
                         text: L("A TRANSCRIBE petal on the audio and video wheels turns speech into a text file (.txt) and subtitles (.srt) with the time of each line, using Apple speech recognition. Pick the spoken language; on-device recognition keeps the audio on your Mac.")),
            WhatsNewItem(symbol: "plus.circle", title: L("Keep a notification longer"),
                         text: L("Click a finished notification (not its buttons) to keep it on screen 30 s longer; click again for more. A small “+1 min · 1:58” tag shows the time left.")),
        ]),
        WhatsNewRelease(version: "1.8.2", headline: L("Playlists downloaded from the web"), items: [
            WhatsNewItem(symbol: "arrow.down.circle", title: L("Incomplete .m3u8 files work"),
                         text: L("A .m3u8 file saved on its own (without its video files) is now read from the web address it was downloaded from, so you can convert it and use the video tools. If a file is missing or the link no longer works, a clear message tells you.")),
        ]),
        WhatsNewRelease(version: "1.8.1", headline: L("Streams (.m3u8) as videos"), items: [
            WhatsNewItem(symbol: "play.rectangle.on.rectangle", title: L("Open .m3u8 videos"),
                         text: L("A local HLS playlist (.m3u8 with its segments) is now a video for Mandarine: convert it to MP4, GIF, MP3… and use the video tools such as frame capture. Results are regular files, never .m3u8. If a segment is missing or on the web, you get a clear message.")),
        ]),
        WhatsNewRelease(version: "1.8.0", headline: L("Your own DaVinci folders"), items: [
            WhatsNewItem(symbol: "folder.badge.gearshape", title: L("Customize the DaVinci tree"),
                         text: L("Settings → DaVinci: rename every folder and subfolder, add or remove some, reorder them, and tick the ones created by default. You can also choose which folder receives dropped videos, sounds or images, and the default project name.")),
        ]),
        WhatsNewRelease(version: "1.7.0", headline: L("Apple ProRes and big batches"), items: [
            WhatsNewItem(symbol: "film.stack", title: L("Apple ProRes"),
                         text: L("A PRORES petal on the video wheel makes a ProRes 422 HQ .mov, ready for editing. Export Video also has an Apple ProRes codec with its profiles (Proxy, LT, 422, 422 HQ, 4444). Interlaced MPEG from camcorders and PowerShots is deinterlaced.")),
            WhatsNewItem(symbol: "square.stack.3d.up", title: L("Batches keep going"),
                         text: L("In a batch, a file that fails no longer stops the others: you get “Saved 8 of 10 — 2 failed”. The Mac also stays awake while Mandarine is working.")),
            WhatsNewItem(symbol: "cursorarrow.rays", title: L("All your files on the wheel"),
                         text: L("When you drag a large selection from Finder, Mandarine now picks up every file, not just the first few.")),
        ]),
        WhatsNewRelease(version: "1.6.0", headline: L("Mandarine in French"), items: [
            WhatsNewItem(symbol: "globe", title: L("Choose your language"),
                         text: L("Settings → General → Language: English, Français, or follow your Mac. Menus, tools, notifications and guides all switch.")),
        ]),
        WhatsNewRelease(version: "1.5.1", headline: L("Swipe to dismiss"), items: [
            WhatsNewItem(symbol: "hand.draw", title: L("Swipe notifications away"),
                         text: L("Swipe a finished notification to the right with two fingers on the trackpad to dismiss it.")),
        ]),
        WhatsNewRelease(version: "1.5.0", headline: L("Keep the original, or replace it"), items: [
            WhatsNewItem(symbol: "arrow.triangle.2.circlepath", title: L("Replace the original"),
                         text: L("Settings → General: results keep your original (default) or replace it. Hold ⌥ when you click a tool's button or drop on a petal to do the opposite — the button even changes to “Replace original”. Drop on a tool with ⌥ held and its window opens in replace mode (⌥-click then keeps both). The old file goes to the Trash.")),
            WhatsNewItem(symbol: "return", title: L("Return runs the tool"),
                         text: L("In a tool window, press Return instead of clicking the main button.")),
            WhatsNewItem(symbol: "bell.badge", title: L("Decide after the fact"),
                         text: L("A finished job has a “Replace original” button in its notification, and “Undo” puts everything back.")),
            WhatsNewItem(symbol: "circle.hexagongrid", title: L("A badge while you drag"),
                         text: L("With ⌥ held, the wheel, the bubbles and the Wii screen say “Replaces the original” before you drop.")),
            WhatsNewItem(symbol: "rectangle.stack", title: L("New notifications"),
                         text: L("A slimmer capsule by default, with the file icon circled by a green arc as the job advances; or a larger card with the buttons underneath (Settings → General → Notifications). The “done” sound now plays in every menu style.")),
            WhatsNewItem(symbol: "sparkles", title: L("What's New"),
                         text: L("This window appears once after each update. You can reopen it from the menu bar icon.")),
        ]),
        WhatsNewRelease(version: "1.4.1", headline: L("HDR videos and little touches"), items: [
            WhatsNewItem(symbol: "film", title: L("HDR videos export correctly"),
                         text: L("An iPhone HDR clip is now exported as 10-bit HEVC instead of a gray, washed-out H.264.")),
            WhatsNewItem(symbol: "hand.point.up.left", title: L("Buttons that react"),
                         text: L("In the Wii screen, buttons and checkboxes grow slightly under the pointer, with new hover and “back to the menu” sounds.")),
        ]),
        WhatsNewRelease(version: "1.4.0", headline: L("Tools live inside the Wii screen"), items: [
            WhatsNewItem(symbol: "tv", title: L("Wii screen, all the way"),
                         text: L("Drop on a tool and the screen zooms into the tile, then the tool opens in a channel panel with “Wii Menu” to go back. CRT look, a hand that closes when you click, and a sound for everything.")),
            WhatsNewItem(symbol: "paintbrush", title: L("Eraser and brush"),
                         text: L("Remove Background lets you paint away what should be transparent, or paint back what was cut by mistake.")),
            WhatsNewItem(symbol: "scissors", title: L("Trim Audio, several times"),
                         text: L("Click the waveform to place the cursor, and tick “Keep trimming” to cut another part without leaving the tool.")),
            WhatsNewItem(symbol: "lock.open", title: L("Full Disk Access, once"),
                         text: L("Mandarine asks once so macOS stops asking folder by folder. Settings → General shows the state.")),
        ]),
        WhatsNewRelease(version: "1.3.9", headline: L("Download counts"), items: [
            WhatsNewItem(symbol: "chart.bar", title: L("Downloads per version"),
                         text: L("Settings → Download shows how many times each release was downloaded (disk image and updates).")),
        ]),
        WhatsNewRelease(version: "1.3.8", headline: L("All features, a shorter guide"), items: [
            WhatsNewItem(symbol: "square.grid.2x2", title: L("All features"),
                         text: L("A window that lists everything Mandarine can do, file type by file type, with a search field. It is built from the real wheels, so it is always up to date.")),
            WhatsNewItem(symbol: "questionmark.circle", title: L("A shorter guide"),
                         text: L("The welcome guide went from ten pages to four; the details live in All features.")),
            WhatsNewItem(symbol: "arrow.down.circle", title: L("Download tab"),
                         text: L("Settings → Download lists the published versions and downloads any of them.")),
        ]),
        WhatsNewRelease(version: "1.3.7", headline: L("Web pages and time left"), items: [
            WhatsNewItem(symbol: "link", title: L("Save a web page"),
                         text: L("Drag a link and use the PDF, MARKDOWN or SCREENSHOT petals to keep the page as a PDF, a Markdown text or a full-page picture.")),
            WhatsNewItem(symbol: "clock", title: L("Time left"),
                         text: L("Long jobs show “About 3 min left” in their notification.")),
        ]),
        WhatsNewRelease(version: "1.3.6", headline: L("Draggable notifications"), items: [
            WhatsNewItem(symbol: "hand.draw", title: L("Take the file from the notification"),
                         text: L("Drag a finished notification onto a Finder window, a message, or back onto the wheel. Notifications without a file carry their text, and stay a little longer.")),
            WhatsNewItem(symbol: "text.alignleft", title: L("Shorter titles"),
                         text: L("Titles are short; the details are in the description.")),
        ]),
        WhatsNewRelease(version: "1.3.5", headline: L("Fixes"), items: [
            WhatsNewItem(symbol: "wrench.and.screwdriver", title: L("Small fixes"), text: L("Stability and polish.")),
        ]),
        WhatsNewRelease(version: "1.3.4", headline: L("Compress a batch into a ZIP"), items: [
            WhatsNewItem(symbol: "doc.zipper", title: L("One archive for a batch"),
                         text: L("Compress can put several files into a single ZIP, and the update notification is simpler.")),
        ]),
        WhatsNewRelease(version: "1.3.3", headline: L("Batches and faces"), items: [
            WhatsNewItem(symbol: "list.number", title: L("One notification per batch"),
                         text: L("Converting ten files shows one line with “3 of 10 done” instead of ten.")),
            WhatsNewItem(symbol: "face.smiling", title: L("Face Select remembers"),
                         text: L("Faces you already picked are remembered, and files can be dragged from the Finder more reliably.")),
        ]),
        WhatsNewRelease(version: "1.3.2", headline: L("Engines without Homebrew"), items: [
            WhatsNewItem(symbol: "arrow.down.circle", title: L("One-click engines"),
                         text: L("Mandarine downloads ffmpeg, yt-dlp and the face model itself — no Homebrew, no Terminal. Updates found while the app was busy resume at the next launch.")),
        ]),
        WhatsNewRelease(version: "1.3.1", headline: L("Fixes"), items: [
            WhatsNewItem(symbol: "wrench.and.screwdriver", title: L("Small fixes"), text: L("Stability and polish.")),
        ]),
        WhatsNewRelease(version: "1.3.0", headline: L("Bubbles"), items: [
            WhatsNewItem(symbol: "circle.circle", title: L("Bubbles menu"),
                         text: L("A new menu style in Settings: bubbles around a stack of your files, with its own entrance animation.")),
        ]),
        WhatsNewRelease(version: "1.2.0", headline: L("Type Select"), items: [
            WhatsNewItem(symbol: "line.3.horizontal.decrease.circle", title: L("Type Select"),
                         text: L("Select files by extension, kind, Finder tag, size or date inside your selection. Tool windows also get new looks in Settings.")),
        ]),
        WhatsNewRelease(version: "1.1.2", headline: L("One update check a day"), items: [
            WhatsNewItem(symbol: "arrow.triangle.2.circlepath", title: L("Quieter updates"),
                         text: L("Mandarine checks for updates once a day, also after your Mac wakes up.")),
        ]),
        WhatsNewRelease(version: "1.1.1", headline: L("Fixes"), items: [
            WhatsNewItem(symbol: "wrench.and.screwdriver", title: L("yt-dlp version"), text: L("Settings shows the right yt-dlp version.")),
        ]),
        WhatsNewRelease(version: "1.1.0", headline: L("Scan and text tools"), items: [
            WhatsNewItem(symbol: "doc.viewfinder", title: L("Scan Document"),
                         text: L("Straighten a photo of a sheet of paper, clean it up and save it as a PDF.")),
            WhatsNewItem(symbol: "character.bubble", title: L("Translate and Summarize"),
                         text: L("Drag some text onto the wheel to translate it or summarize it on your Mac.")),
        ]),
        WhatsNewRelease(version: "1.0.1", headline: L("Fixes"), items: [
            WhatsNewItem(symbol: "wrench.and.screwdriver", title: L("Build fix"), text: L("The release is now built on the latest macOS.")),
        ]),
        WhatsNewRelease(version: "1.0.0", headline: L("Mandarine"), items: [
            WhatsNewItem(symbol: "hand.draw", title: L("Drag, tap, drop"),
                         text: L("Drag a file, tap ⇧ ⌘ or ⌃ and a wheel appears under your cursor: convert, edit, or act. Everything runs on your Mac.")),
        ]),
    ] }

    /// Versions à présenter : celles plus récentes que la dernière vue, sans dépasser la version installée (au plus trois).
    static func pending(since last: String, current: String) -> [WhatsNewRelease] {
        Array(releases.filter { YtDlpUpdater.isNewer($0.version, than: last) && !YtDlpUpdater.isNewer($0.version, than: current) }.prefix(3))
    }

    /// Au lancement : montre les nouveautés une fois après une mise à jour. Première installation : rien (le guide d'accueil suffit).
    static func showIfNeeded() {
        let d = UserDefaults.standard
        let current = (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "0"
        var last = d.string(forKey: "lastSeenVersion") ?? ""
        // Version d'avant cette fonction : si l'app a déjà servi (réglages ou vérifications de mise à jour présents), c'est une mise à jour, pas une première installation.
        if last.isEmpty, ["lastUpdateCheck", "fullDiskAccessAsked", "showWelcome", "appearance"].contains(where: { d.object(forKey: $0) != nil }) { last = "1.3.9" }
        guard !last.isEmpty, last != current else { d.set(current, forKey: "lastSeenVersion"); return }
        let list = pending(since: last, current: current)
        if !list.isEmpty { WhatsNewWindowController.show(highlighting: list.map(\.version)) }
        d.set(current, forKey: "lastSeenVersion")          // noté une fois la fenêtre demandée (et pas avant, pour ne rien perdre si le lancement échoue)
    }
}

struct WhatsNewView: View {
    let releases: [WhatsNewRelease]
    var highlighted: Set<String> = []          // versions apparues depuis la dernière fois : repérées par une pastille « NEW »
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 12) {
                            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 46, height: 46)
                            Text(L("What's new")).font(.system(size: 30, weight: .bold)).foregroundStyle(Theme.text)
                        }
                        Text(highlighted.isEmpty ? L("Every version, newest first.") : L("The new versions are marked; scroll down for the earlier ones.")).font(.system(size: 13)).foregroundStyle(Theme.muted)
                    }
                    ForEach(releases, id: \.version) { r in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                Text(L(r.version)).font(.system(size: 12, weight: .bold).monospacedDigit()).foregroundStyle(.white)
                                    .padding(.horizontal, 9).padding(.vertical, 3).background(Capsule().fill(highlighted.isEmpty || highlighted.contains(r.version) ? Theme.orange : Color(white: 0.62)))
                                Text(L(r.headline)).font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.text)
                                if highlighted.contains(r.version) { Text(L("NEW")).font(.system(size: 9.5, weight: .heavy)).tracking(0.8).foregroundStyle(Theme.orange) }
                            }
                            ForEach(r.items, id: \.title) { it in
                                HStack(alignment: .top, spacing: 13) {
                                    Image(systemName: it.symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.orange)
                                        .frame(width: 36, height: 36).background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.orange.opacity(0.13)))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(L(it.title)).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(Theme.text)
                                        Text(L(it.text)).font(.system(size: 12.5)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true).lineSpacing(1.5)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 38).padding(.top, 44).padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Button(L("See all features")) { close(); FeaturesWindowController.show() }.buttonStyle(PillButtonStyle())
                Spacer()
                Button(L("Got it")) { close() }.buttonStyle(PillButtonStyle(prominent: true))
            }
            .padding(.horizontal, 38).padding(.vertical, 16)
            .overlay(Divider().opacity(0.6), alignment: .top)
        }
        .frame(width: 600, height: 620)
        .background(Color.white)
        .environment(\.colorScheme, .light)
    }
}

final class WhatsNewWindowController: NSObject, NSWindowDelegate {
    static let shared = WhatsNewWindowController()
    private var window: NSWindow?

    /// Toutes les versions, la plus récente d'abord ; `highlighting` : celles à signaler comme nouvelles.
    static func show(highlighting: [String] = []) { shared.present(WhatsNew.releases, highlighted: Set(highlighting)) }

    private func present(_ list: [WhatsNewRelease], highlighted: Set<String>) {
        window?.close()
        let host = NSHostingView(rootView: WhatsNewView(releases: list, highlighted: highlighted, close: { [weak self] in self?.window?.close() }))
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 620), styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        w.titleVisibility = .hidden
        w.titlebarAppearsTransparent = true
        w.isMovableByWindowBackground = true
        w.backgroundColor = .white
        w.appearance = NSAppearance(named: .aqua)
        w.contentView = host
        w.isReleasedWhenClosed = false
        w.delegate = self
        w.center()
        window = w
        // juste après une mise à jour l'app se relance en arrière-plan : la fenêtre se place au-dessus de tout un instant pour qu'on la voie
        w.level = .floating
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
        w.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak w] in w?.level = .normal }
    }

    func windowWillClose(_ notification: Notification) { window?.contentView = nil; window = nil }
}

/// Astuce affichée une seule fois, à la première ouverture d'un outil qui peut remplacer l'original.
enum ReplaceTip {
    private static let key = "replaceTipShown"
    static func maybeShow(for id: ToolID) {
        guard id.replacesOriginal, !ToolRegistry.isDirect(id), !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
            let tid = UUID()
            let sym = ReplaceMode.shared.symbol
            Toast.shared.add(ToastItem(id: tid, phase: .done, title: L("Tip: keep or replace"),
                                       subtitle: L("Hold \(sym) while you click the button to replace the original instead of keeping both — the old file goes to the Trash. The default is in Settings → General."),
                                       action: ("Got it", { Toast.shared.remove(tid) }), sticky: true))
        }
    }
}
