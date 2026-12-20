//
//  LibraryView.swift
//  IntervalTimer
//
//  Purpose: Home screen listing saved routines with create, duplicate, delete, and open actions.
//  Owner: T10 Library feature (plan.md 4.8)
//  Depends on: LibraryViewModel, EditorView, RoutineStoring, AccessibilityID
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// The library screen, the root of the app.
struct LibraryView: View {
  @State private var viewModel: LibraryViewModel
  @State private var detail: RoutineSpec?
  @State private var editor: EditorRequest?
  @State private var running: RoutineSpec?
  private let environment: AppEnvironment

  /// What the editor sheet opens with.
  private struct EditorRequest: Identifiable {
    let id = UUID()
    /// The routine to edit, or `nil` for a new routine.
    let routine: RoutineSpec?
  }

  /// Creates the library over the environment; the run and editor screens use its other services.
  init(environment: AppEnvironment) {
    self.environment = environment
    _viewModel = State(initialValue: LibraryViewModel(store: environment.routineStore))
  }

  var body: some View {
    NavigationStack {
      Group {
        if viewModel.isEmpty { emptyState } else { list }
      }
      .navigationTitle(LibraryStrings.title)
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button {
            editor = EditorRequest(routine: nil)
          } label: {
            Image(systemName: "plus")
          }
          .accessibilityLabel(LibraryStrings.addRoutine)
          .accessibilityIdentifier(AccessibilityID.libraryAdd.identifier)
        }
      }
    }
    .sheet(item: $detail) { routine in
      RoutineDetailView(
        routine: routine,
        onStart: { open(routine, thenRun: true) },
        onEdit: { open(routine, thenRun: false) },
        onClose: { detail = nil })
    }
    .sheet(item: $editor, onDismiss: viewModel.reload) { request in
      EditorView(
        viewModel: EditorViewModel(
          routine: request.routine, store: environment.routineStore,
          cuePlayer: environment.cuePlayer)
      ) { _ in editor = nil }
    }
    .fullScreenCover(item: $running, onDismiss: viewModel.reload) { routine in
      RunView(routine: routine, environment: environment) { running = nil }
    }
    .alert(deleteTitle, isPresented: deleteDialogBinding) {
      Button(LibraryStrings.delete, role: .destructive) { viewModel.confirmDelete() }
        .accessibilityIdentifier(AccessibilityID.libraryDeleteConfirm.identifier)
      Button(LibraryStrings.cancel, role: .cancel) { viewModel.cancelDelete() }
        .accessibilityIdentifier(AccessibilityID.libraryDeleteCancel.identifier)
    } message: {
      Text(LibraryStrings.deleteMessage)
    }
    .alert(
      LibraryStrings.errorTitle,
      isPresented: Binding(
        get: { viewModel.errorMessage != nil },
        set: { if !$0 { viewModel.errorMessage = nil } })
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(viewModel.errorMessage ?? "")
    }
  }

  private var emptyState: some View {
    VStack {
      ContentUnavailableView {
        Label(LibraryStrings.emptyTitle, systemImage: "timer")
      } description: {
        Text(LibraryStrings.emptyDescription)
      } actions: {
        Button(LibraryStrings.createRoutine) { editor = EditorRequest(routine: nil) }
          .buttonStyle(.borderedProminent)
          .accessibilityIdentifier(AccessibilityID.libraryEmptyCreate.identifier)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(AccessibilityID.libraryEmptyState.identifier)
  }

  private var list: some View {
    List {
      ForEach(Array(viewModel.rows.enumerated()), id: \.element.id) { index, row in
        RoutineRowView(row: row, index: index)
          .onTapGesture { detail = viewModel.routine(id: row.id) }
          .accessibilityAddTraits(.isButton)
          .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(LibraryStrings.delete, role: .destructive) {
              viewModel.requestDelete(id: row.id)
            }
            .accessibilityIdentifier(AccessibilityID.libraryDelete.identifier)
            Button(LibraryStrings.duplicate) { viewModel.duplicate(id: row.id) }
              .tint(.blue)
              .accessibilityIdentifier(AccessibilityID.libraryDuplicate.identifier)
          }
      }
    }
    .accessibilityIdentifier(AccessibilityID.libraryList.identifier)
  }

  private var deleteTitle: String {
    LibraryStrings.deleteTitle(name: viewModel.pendingDelete?.name ?? "")
  }

  private var deleteDialogBinding: Binding<Bool> {
    Binding(
      get: { viewModel.pendingDelete != nil },
      set: { if !$0 { viewModel.cancelDelete() } })
  }

  /// Closes the detail sheet, then presents the editor or run screen once it is gone.
  private func open(_ routine: RoutineSpec, thenRun: Bool) {
    detail = nil
    Task { @MainActor in
      if thenRun { running = routine } else { editor = EditorRequest(routine: routine) }
    }
  }
}
