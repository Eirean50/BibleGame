import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'package:itlective/menu_music.dart';
import 'package:itlective/ui_click_sound.dart';

// Browser harness for the production web implementation (no mocked audio).
void main() {
  final music = MenuMusic();
  void button(String id, Future<void> Function() action) {
    web.document
        .getElementById(id)!
        .addEventListener(
          'click',
          ((web.Event _) {
            unawaited(action());
          }).toJS,
        );
  }

  button('start', music.start);
  button('stop', music.stop);
  button('dispose', music.dispose);
  var clicks = 0;
  button('click', () async {
    UiClickSound.wrap(() {
      web.document.body!.setAttribute('data-clicks', '${++clicks}');
    })!();
  });
  unawaited(music.start());
  web.document.body!.setAttribute('data-ready', 'true');
}
