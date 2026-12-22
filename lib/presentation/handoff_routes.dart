/// Named routes into the M60.2 handoff screens, registered in `app.dart`.
///
/// Screens that fleet code can reach through imports (the host list and its
/// sheets) open handoff by name, so the import graph from fleet never reaches
/// `lib/presentation/handoff/` (see `test/handoff_architecture_test.dart`).
const newPhoneHandoffRoute = '/handoff/new-phone';
