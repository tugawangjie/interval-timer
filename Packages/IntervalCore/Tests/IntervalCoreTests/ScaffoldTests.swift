// Purpose: smoke test proving the core test layer runs under `make test-core`.
// Implements: plan.md section 5.1 (core unit tests layer).

import Testing

@testable import IntervalCore

@Test func coreModuleNameIsStable() {
  #expect(IntervalCoreInfo.moduleName == "IntervalCore")
}
