import Cocoa
import Carbon

// Hebrew and English keyboard mappings
let hebrewToEnglish: [Character: Character] = [
    "ש": "a", "נ": "b", "ב": "c", "ג": "d", "ק": "e", "כ": "f", "ע": "g", "י": "h", "ן": "i", "ח": "j",
    "ל": "k", "ך": "l", "צ": "m", "מ": "n", "ם": "o", "פ": "p", "/": "q", "ר": "r", "ד": "s", "א": "t",
    "ו": "u", "ה": "v", "'": "w", "ס": "x", "ט": "y", "ז": "z", ";": "w", ",": "'", ".": "/",
    "ף": ";", "ץ": ".", "ת": ",", "׳": "w"
]

let englishToHebrew: [Character: Character] = [
    "a": "ש", "b": "נ", "c": "ב", "d": "ג", "e": "ק", "f": "כ", "g": "ע", "h": "י", "i": "ן", "j": "ח",
    "k": "ל", "l": "ך", "m": "צ", "n": "מ", "o": "ם", "p": "פ", "q": "/", "r": "ר", "s": "ד", "t": "א",
    "u": "ו", "v": "ה", "w": "'", "x": "ס", "y": "ט", "z": "ז", ";": "ף", ".": "ץ", ",": "ת",
    "'": ",", "/": "."
]

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var hotKeyRef: EventHotKeyRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Create menu bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.title = "🔄"
        }

        // Create menu
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Swap Selected Text (⌘⇧S)", action: #selector(swapText), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "How to use", action: #selector(showHelp), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        statusItem.menu = menu

        // Register global hotkey (Cmd+Shift+S)
        registerHotKey()

        print("HebrewEnglishSwapper is running! Use ⌘⇧S to swap text.")
    }

    func registerHotKey() {
        var hotKeyID = EventHotKeyID()
        hotKeyID.signature = OSType(0x48455357) // "HESW"
        hotKeyID.id = 1

        var eventType = EventTypeSpec()
        eventType.eventClass = OSType(kEventClassKeyboard)
        eventType.eventKind = UInt32(kEventHotKeyPressed)

        // Install handler
        InstallEventHandler(GetApplicationEventTarget(), { (_, event, _) -> OSStatus in
            let appDelegate = NSApplication.shared.delegate as! AppDelegate
            appDelegate.swapText()
            return noErr
        }, 1, &eventType, nil, nil)

        // Register Cmd+Shift+S (S = keycode 1)
        let modifiers: UInt32 = UInt32(cmdKey | shiftKey)
        RegisterEventHotKey(1, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    @objc func swapText() {
        // Get current pasteboard content to restore later
        let pasteboard = NSPasteboard.general
        let originalContent = pasteboard.string(forType: .string)

        // Simulate Cmd+C to copy selected text
        simulateKeyPress(keyCode: 8, flags: .maskCommand) // C key

        // Small delay to let copy complete
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let text = pasteboard.string(forType: .string) {
                let swappedText = self.swapLanguage(text)

                // Put swapped text on pasteboard
                pasteboard.clearContents()
                pasteboard.setString(swappedText, forType: .string)

                // Simulate Cmd+V to paste
                self.simulateKeyPress(keyCode: 9, flags: .maskCommand) // V key

                // Restore original clipboard after a delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    if let original = originalContent {
                        pasteboard.clearContents()
                        pasteboard.setString(original, forType: .string)
                    }
                }
            }
        }
    }

    func swapLanguage(_ text: String) -> String {
        var result = ""

        // Detect if text is primarily Hebrew or English
        let hebrewCount = text.filter { hebrewToEnglish[$0] != nil }.count
        let englishCount = text.filter { englishToHebrew[Character($0.lowercased())] != nil && $0.isLetter }.count

        let isHebrew = hebrewCount > englishCount

        for char in text {
            if isHebrew {
                if let mapped = hebrewToEnglish[char] {
                    result.append(mapped)
                } else {
                    result.append(char)
                }
            } else {
                let lowerChar = Character(char.lowercased())
                if let mapped = englishToHebrew[lowerChar] {
                    result.append(mapped)
                } else {
                    result.append(char)
                }
            }
        }

        return result
    }

    func simulateKeyPress(keyCode: CGKeyCode, flags: CGEventFlags) {
        let source = CGEventSource(stateID: .hidSystemState)

        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true)
        keyDown?.flags = flags
        keyDown?.post(tap: .cghidEventTap)

        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
        keyUp?.flags = flags
        keyUp?.post(tap: .cghidEventTap)
    }

    @objc func showHelp() {
        let alert = NSAlert()
        alert.messageText = "How to Use"
        alert.informativeText = """
        1. Select any text that was typed in the wrong keyboard layout
        2. Press ⌘⇧S (Command + Shift + S)
        3. The text will be automatically converted!

        Example:
        "שדקךך" → "hello"
        "hello" → "שדקךך"

        The app detects the language automatically.
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

// Create and run the application
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // Menu bar only, no dock icon
app.run()
