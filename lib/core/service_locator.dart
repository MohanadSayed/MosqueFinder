import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';

/// Simple service locator — set once in main() before runApp, then any
/// screen can retrieve it via getViewModel(). No external DI package required.
class ServiceLocator {
  static MosqueViewModel? _viewModel;

  static void setViewModel(MosqueViewModel vm) => _viewModel = vm;
  static MosqueViewModel getViewModel() =>
      _viewModel ?? MosqueViewModel.empty();
}
