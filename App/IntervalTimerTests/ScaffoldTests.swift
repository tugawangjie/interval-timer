// Purpose: smoke test proving the app unit test layer runs under `make test-app`.
// Implements: plan.md section 5.1 (app unit tests layer).

import IntervalCore
import Testing

@testable import IntervalTimer

@Test func appLinksCorePackage() {
  #expect(IntervalCoreInfo.moduleName == "IntervalCore")
}
