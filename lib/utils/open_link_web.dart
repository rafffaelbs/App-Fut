import 'dart:js_interop';

const bool canOpenLinks = true;

@JS('window.open')
external void _windowOpen(String url, String target, String features);

void openLink(String url) => _windowOpen(url, '_blank', 'noopener,noreferrer');
