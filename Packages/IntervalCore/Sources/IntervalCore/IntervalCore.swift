// Purpose: module anchor for IntervalCore so the package builds before real types land.
// Implements: plan.md section 4.1 (IntervalCore is the logic layer, no platform imports).

/// Namespace for package-level constants.
public enum IntervalCoreInfo {
  /// Name of the module, used by the scaffold smoke tests in every test layer.
  public static let moduleName = "IntervalCore"
}
