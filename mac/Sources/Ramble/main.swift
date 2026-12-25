import AppKit

// Ramble for Mac: press your shortcut, talk, press it again. Clean text is copied, and pasted where macOS allows it.
let app = NSApplication.shared
let ramble = AppDelegate()
app.delegate = ramble
app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
app.run()
