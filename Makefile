# Purpose: single entry point for build, lint, and test (plan.md section 6).
# Every target here is what CI and task agents run; keep names stable.

SIMULATOR ?= iPhone 17 Pro
DESTINATION = platform=iOS Simulator,name=$(SIMULATOR)
# Optional: set RESULT_DIR to also write .xcresult bundles there (CI uploads them on failure).
# Optional: set SWIFT_TEST_FLAGS (for example --enable-code-coverage) for test-core.
RESULT_DIR ?=
SWIFT_TEST_FLAGS ?=
RESULT_BUNDLE = $(if $(RESULT_DIR),-resultBundlePath '$(RESULT_DIR)/$(1).xcresult')
PROJECT = IntervalTimer.xcodeproj
SWIFT_DIRS = App Packages/IntervalCore/Sources Packages/IntervalCore/Tests

.PHONY: bootstrap generate lint format test-core test-app test-ui test-ui-repeat test

bootstrap:
	@command -v xcodegen >/dev/null 2>&1 || brew install xcodegen
	@$(MAKE) generate

generate:
	xcodegen generate --spec project.yml

lint:
	swift format lint --strict --recursive $(SWIFT_DIRS)

format:
	swift format format --in-place --recursive $(SWIFT_DIRS)

test-core:
	cd Packages/IntervalCore && swift test $(SWIFT_TEST_FLAGS)

test-app: generate
	xcodebuild test -project $(PROJECT) -scheme IntervalTimer \
		-destination '$(DESTINATION)' -only-testing:IntervalTimerTests \
		$(call RESULT_BUNDLE,app-tests)

test-ui: generate
	xcodebuild test -project $(PROJECT) -scheme IntervalTimer \
		-destination '$(DESTINATION)' -only-testing:IntervalTimerUITests \
		$(call RESULT_BUNDLE,ui-tests)

test-ui-repeat: generate
	xcodebuild test -project $(PROJECT) -scheme IntervalTimer \
		-destination '$(DESTINATION)' -only-testing:IntervalTimerUITests \
		-test-iterations 3 -run-tests-until-failure

test: lint test-core test-app test-ui
