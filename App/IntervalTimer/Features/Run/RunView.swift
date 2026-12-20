//
//  RunView.swift
//  IntervalTimer
//
//  Purpose: Full-screen run screen showing label, countdown, next label, and controls.
//  Owner: T12 Run feature
//  Depends on: RunViewModel, RunDoneView, RunStrings, AccessibilityID, TestHooksOverlay
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// The screen shown while a routine runs, and the Done screen once it completes.
///
/// Layout only; decisions live in ``RunViewModel``. Spec: Running a workout.
struct RunView: View {
  @State private var viewModel: RunViewModel
  private let onClose: () -> Void
  /// The log elements must live inside this screen because a full-screen cover hides the root.
  private let testHooks: TestHooks
  @ScaledMetric(relativeTo: .largeTitle) private var countdownSize: CGFloat = 112
  /// Supporting text on the run screen, darker than `.secondary` so it stays legible from a distance.
  private static let supportingText = Color.primary.opacity(0.72)

  /// Creates the screen for one run.
  /// - Parameters:
  ///   - routine: The routine to run.
  ///   - environment: Services for the run.
  ///   - onClose: Called when the user leaves, after Stop is confirmed or Back to Library is tapped.
  init(routine: RoutineSpec, environment: AppEnvironment, onClose: @escaping () -> Void) {
    _viewModel = State(
      initialValue: RunViewModel(
        routine: routine, clock: environment.clock, cuePlayer: environment.cuePlayer,
        liveActivity: environment.liveActivity, idleTimer: environment.idleTimer))
    self.onClose = onClose
    self.testHooks = environment.testHooks
  }

  var body: some View {
    Group {
      if viewModel.phase == .done {
        RunDoneView(totalText: viewModel.totalText, onBack: onClose)
      } else {
        runContent
      }
    }
    // A full-screen cover has no background of its own, so the library would show through.
    .background(Color(.systemBackground).ignoresSafeArea())
    .overlay(alignment: .topLeading) { TestHooksOverlay(hooks: testHooks) }
    .onAppear { viewModel.start() }
    .onDisappear { viewModel.viewDidDisappear() }
    .onChange(of: viewModel.phase) { _, phase in
      if phase == .stopped {
        AppLog.run.notice("phase stopped, closing run screen")
        onClose()
      }
    }
  }

  private var runContent: some View {
    VStack(spacing: 0) {
      Spacer(minLength: 16)
      VStack(spacing: 12) {
        Text(viewModel.label)
          .font(.largeTitle.weight(.semibold))
          .multilineTextAlignment(.center)
          .minimumScaleFactor(0.5)
          .accessibilityIdentifier(AccessibilityID.runLabel.identifier)
        Text(viewModel.countdownText)
          .font(.system(size: countdownSize, weight: .bold, design: .rounded))
          .monospacedDigit()
          .lineLimit(1)
          .minimumScaleFactor(0.3)
          .opacity(viewModel.isPaused ? 0.6 : 1)
          .accessibilityIdentifier(AccessibilityID.runCountdown.identifier)
        Text(RunStrings.paused)
          .font(.title3.weight(.semibold))
          .foregroundStyle(Self.supportingText)
          .opacity(viewModel.isPaused ? 1 : 0)
          .accessibilityHidden(!viewModel.isPaused)
        Text(viewModel.nextText)
          .font(.title3)
          .foregroundStyle(Self.supportingText)
          .multilineTextAlignment(.center)
          .accessibilityIdentifier(AccessibilityID.runNext.identifier)
      }
      .padding(.horizontal, 24)
      Spacer(minLength: 16)
      controls
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .alert(
      RunStrings.stopTitle, isPresented: $viewModel.isStopConfirmationPresented
    ) {
      Button(RunStrings.stopConfirm, role: .destructive) { viewModel.confirmStop() }
        .accessibilityIdentifier(AccessibilityID.runStopConfirm.identifier)
      Button(RunStrings.stopCancel, role: .cancel) { viewModel.cancelStop() }
        .accessibilityIdentifier(AccessibilityID.runStopCancel.identifier)
    } message: {
      Text(RunStrings.stopMessage)
    }
  }

  private var controls: some View {
    VStack(spacing: 12) {
      if viewModel.isPaused {
        Button {
          viewModel.resume()
        } label: {
          Text(RunStrings.resume).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityLabel(RunStrings.resumeAccessibility)
        .accessibilityIdentifier(AccessibilityID.runResume.identifier)
      } else {
        Button {
          viewModel.pause()
        } label: {
          Text(RunStrings.pause).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityLabel(RunStrings.pauseAccessibility)
        .accessibilityIdentifier(AccessibilityID.runPause.identifier)
      }
      Button(role: .destructive) {
        viewModel.requestStop()
      } label: {
        Text(RunStrings.stop).frame(maxWidth: .infinity)
      }
      .buttonStyle(.bordered)
      .accessibilityLabel(RunStrings.stopAccessibility)
      .accessibilityIdentifier(AccessibilityID.runStop.identifier)
    }
    .controlSize(.large)
    .font(.title3.weight(.semibold))
    .padding(.horizontal, 24)
    .padding(.bottom, 24)
  }
}
