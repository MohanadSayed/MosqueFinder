import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';

/// Lightweight service locator holding the shared [MosqueViewModel] instance.
///
/// Registered once during startup in `main.dart` and read by screens without
/// requiring an external dependency-injection package.
class ServiceLocator {
  ServiceLocator._();

  static MosqueViewModel? _viewModel;

  static void setViewModel(MosqueViewModel vm) => _viewModel = vm;

  /// Returns the registered ViewModel, or a safe empty fallback in isolated tests.
  static MosqueViewModel getViewModel() =>
      _viewModel ?? MosqueViewModel.empty();
}
