# th_paste_button

Apple's own Paste button as a Flutter widget, in a package of its own beside `th_system_settings`.

- **`ThPasteControl`** shows `UIPasteControl`: one tap hands over the link or the text on the clipboard, with no notice and no question of the phone. It fills the box it is given. Its label is Apple's.
- **`ThPasteControl.hasWebLink()`** says whether a web link lies on the clipboard. It uses `hasURLs` and `detectPatterns`, which read nothing.

**iOS 16 and later.** On an older iPhone, on Android and everywhere else `hasWebLink()` answers `false`; Android and the others draw nothing.

The phone trusts the button only where it is fully seen: draw nothing over it, keep it opaque, and give its two colours a clear contrast.

```yaml
dependencies:
  th_paste_button:
    git:
      url: https://github.com/niktravelhunter/th-system-settings.git
      ref: <commit>
      path: th_paste_button
```

iOS builds it through CocoaPods (`ios/th_paste_button.podspec`). MIT, see [LICENSE](LICENSE).
