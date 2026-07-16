/// Which experience the shell locked onto for this install.
///
/// - [portal]  — returning user previously routed to the WebView.
/// - [garden]  — returning user previously routed to the native game.
/// - [fresh]   — first launch, not yet decided.
enum EntryMode {
  portal,
  garden,
  fresh;

  static EntryMode restore(String? raw) {
    switch (raw) {
      case 'portal':
        return EntryMode.portal;
      case 'garden':
        return EntryMode.garden;
      default:
        return EntryMode.fresh;
    }
  }

  String persistKey() => name;
}
