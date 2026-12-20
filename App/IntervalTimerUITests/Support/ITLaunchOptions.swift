//
//  ITLaunchOptions.swift
//  IntervalTimerUITests
//
//  Purpose: Test-side description of the launch arguments in plan.md 4.9.
//  Owner: T09 UI test infrastructure
//  Depends on: none
//  Must not import: n/a
//

import Foundation

/// Launch hooks a UI test asks for. `-uiTesting` is always added by ``ITUITestCase``.
struct ITLaunchOptions {
  /// Adds `-resetStore`.
  var resetStore = true
  /// Adds `-skipSample`.
  var skipSample = true
  /// Adds `-fixture <name>`.
  var fixture: String?
  /// Adds `-cueLog`.
  var cueLog = false
  /// Adds `-fakeLiveActivity`.
  var fakeLiveActivity = false
  /// Leaves out `-uiTesting`, so animations stay on as they do on a device.
  var animated = false
  /// Adds `-UIPreferredContentSizeCategoryName <category>` to force a Dynamic Type size.
  var contentSizeCategory: String?

  /// Creates options; every parameter has the default used by most tests.
  init(
    resetStore: Bool = true, skipSample: Bool = true, fixture: String? = nil,
    cueLog: Bool = false, fakeLiveActivity: Bool = false, contentSizeCategory: String? = nil,
    animated: Bool = false
  ) {
    self.animated = animated
    self.resetStore = resetStore
    self.skipSample = skipSample
    self.fixture = fixture
    self.cueLog = cueLog
    self.fakeLiveActivity = fakeLiveActivity
    self.contentSizeCategory = contentSizeCategory
  }

  /// The argument vector for these options and the given store file.
  func arguments(storeURL: URL) -> [String] {
    var result = ["-storeURL", storeURL.path]
    if !animated { result.insert("-uiTesting", at: 0) }
    if resetStore { result.append("-resetStore") }
    if skipSample { result.append("-skipSample") }
    if let fixture { result += ["-fixture", fixture] }
    if cueLog { result.append("-cueLog") }
    if fakeLiveActivity { result.append("-fakeLiveActivity") }
    if let contentSizeCategory {
      result += ["-UIPreferredContentSizeCategoryName", contentSizeCategory]
    }
    return result
  }
}
