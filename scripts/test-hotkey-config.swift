import Carbon.HIToolbox
import Foundation

@main
struct HotkeyConfigTests {
    private static func check(_ condition: Bool, _ message: String) {
        if !condition {
            fputs("FAIL: \(message)\n", stderr)
            exit(1)
        }
    }

    static func main() throws {
        // 1. Key-based shortcuts using kVK_ANSI_A (keyCode 0) must not collide with
        //    modifier-only chords.
        let cmdA = HotkeyConfig(keyCode: UInt32(kVK_ANSI_A), modifiers: UInt32(cmdKey), mode: .tapToToggle)
        check(!cmdA.isModifierOnly, "⌘A must not be classified as modifier-only")
        check(cmdA.isValid, "⌘A must be valid")
        check(cmdA.shortcutDisplayString == "⌘A", "⌘A display string should be ⌘A, got \(cmdA.shortcutDisplayString)")

        let ctrlOptAHold = HotkeyConfig(
            keyCode: UInt32(kVK_ANSI_A),
            modifiers: UInt32(controlKey | optionKey),
            mode: .holdToTalk
        )
        check(!ctrlOptAHold.isModifierOnly, "⌃⌥A must not be modifier-only")
        check(ctrlOptAHold.displayString == "⌃⌥A  (hold)", "unexpected hold display: \(ctrlOptAHold.displayString)")

        // Round-trip encode/decode preserves key-based kVK_ANSI_A.
        let encodedCmdA = try JSONEncoder().encode(cmdA)
        let decodedCmdA = try JSONDecoder().decode(HotkeyConfig.self, from: encodedCmdA)
        check(decodedCmdA == cmdA, "⌘A round-trip should match")
        check(!decodedCmdA.isModifierOnly, "decoded ⌘A must remain key-based")

        // 2. Modifier-only shortcuts preserve keyCode == 0 for rollback compatibility
        //    while explicitly marking isModifierOnly == true.
        let optShift = HotkeyConfig.defaultHotkey
        check(optShift.isModifierOnly, "defaultHotkey must be modifier-only")
        check(optShift.keyCode == HotkeyConfig.modifierOnlyKeyCode, "modifier-only keyCode should stay 0 for rollback compatibility")
        check(optShift.shortcutDisplayString == "⌥⇧", "defaultHotkey display should be ⌥⇧")
        check(optShift.isValid, "⌥⇧ must be valid")

        let encodedOptShift = try JSONEncoder().encode(optShift)
        let decodedOptShift = try JSONDecoder().decode(HotkeyConfig.self, from: encodedOptShift)
        check(decodedOptShift == optShift, "modifier-only round-trip should match")
        check(decodedOptShift.isModifierOnly, "decoded defaultHotkey must remain modifier-only")

        // 3. Legacy v3.3.5 JSON without `isModifierOnly` decodes keyCode 0 as modifier-only.
        let legacyModifierJSON = #"{"keyCode":0,"modifiers":2560,"mode":"tapToToggle","sideMask":10}"#.data(using: .utf8)!
        let legacyModifier = try JSONDecoder().decode(HotkeyConfig.self, from: legacyModifierJSON)
        check(legacyModifier.isModifierOnly, "legacy keyCode 0 JSON must decode as modifier-only")
        check(legacyModifier.sideMask == 10, "legacy sideMask must be preserved")

        let legacyKeyJSON = #"{"keyCode":49,"modifiers":6144,"mode":"holdToTalk"}"#.data(using: .utf8)!
        let legacyKey = try JSONDecoder().decode(HotkeyConfig.self, from: legacyKeyJSON)
        check(!legacyKey.isModifierOnly, "legacy non-zero keyCode JSON must decode as key-based")
        check(legacyKey.shortcutDisplayString == "⌃⌥Space", "legacy key display mismatch: \(legacyKey.shortcutDisplayString)")

        // 4. External hotkey using kVK_ANSI_A displays "A" and detects conflicts cleanly.
        let externalA = ExternalHotkeyConfig(
            enabled: true,
            keyCode: UInt32(kVK_ANSI_A),
            modifiers: UInt32(controlKey | optionKey),
            mode: .tapToToggle
        )
        check(externalA.shortcutDisplayString == "⌃⌥A", "external ⌃⌥A display mismatch: \(externalA.shortcutDisplayString)")
        check(externalA.conflicts(with: ctrlOptAHold), "external ⌃⌥A should conflict with primary ⌃⌥A")
        check(!externalA.conflicts(with: optShift), "external ⌃⌥A must not conflict with modifier-only ⌥⇧")

        // 5. Single standard modifier remains rejected; Fn alone remains allowed.
        check(!HotkeyConfig.modifierOnly(modifiers: UInt32(cmdKey)).isValid, "bare ⌘ must be invalid")
        check(HotkeyConfig.modifierOnly(modifiers: HotkeyConfig.fnBit).isValid, "bare 🌐/Fn must be valid")

        print("Hotkey config tests passed")
    }
}
