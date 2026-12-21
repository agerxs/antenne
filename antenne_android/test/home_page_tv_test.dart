import 'dart:io';

import 'package:antenne/core/library.dart';
import 'package:antenne/ui/device.dart';
import 'package:antenne/ui/home_page.dart';
import 'package:antenne/ui/library_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoPasswords implements PasswordStore {
  @override
  Future<String?> read(String playlistId) async => null;
  @override
  Future<void> write(String playlistId, String password) async {}
  @override
  Future<void> delete(String playlistId) async {}
}

/// Pousse l'accueil sur un téléviseur 1080p (960 × 540 points), puis descend à la télécommande
/// jusqu'en bas. Rend les textes de tout ce que la sélection a traversé.
Future<Set<String>> _walkDown(WidgetTester tester, {bool withPlaylist = false}) async {
  isTelevision = true;
  addTearDown(() => isTelevision = false);
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  final directory = Directory.systemTemp.createTempSync('antenne_home');
  addTearDown(() => directory.deleteSync(recursive: true));
  final library = (await tester.runAsync(() async {
    final library = await Library.load(directory: directory, cacheDirectory: directory, passwords: _NoPasswords());
    if (withPlaylist) await library.addFile('Test', 'test.m3u', '#EXTM3U\n#EXTINF:-1,Une\nhttp://127.0.0.1/1.m3u8\n');
    return library;
  }))!;

  await tester.pumpWidget(LibraryScope(library: library, child: const MaterialApp(home: HomePage())));
  await tester.pumpAndSettle();

  final reached = <String>{};
  void collect() {
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused == null) return;
    final texts = find.descendant(of: find.byWidget(focused.widget), matching: find.byType(Text)).evaluate();
    reached.addAll(texts.map((e) => (e.widget as Text).data ?? ''));
  }

  collect();
  for (var i = 0; i < 12; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    collect();
  }
  return reached;
}

void main() {
  testWidgets('sans playlist, la télécommande atteint « Ajouter une playlist »', (tester) async {
    final reached = await _walkDown(tester);
    expect(reached, contains('Ajouter une playlist'), reason: 'atteint : $reached');
  });

  testWidgets('avec une playlist, la télécommande atteint aussi « Ajouter une playlist »', (tester) async {
    final reached = await _walkDown(tester, withPlaylist: true);
    expect(reached, containsAll(['Test', 'Ajouter une playlist']), reason: 'atteint : $reached');
  });

  testWidgets('à la télécommande, Droite sur une playlist ouvre ses actions', (tester) async {
    await _walkDown(tester, withPlaylist: true);
    for (var i = 0; i < 12; i++) {
      final focused = FocusManager.instance.primaryFocus?.context;
      final onPlaylist = focused != null &&
          find.descendant(of: find.byWidget(focused.widget), matching: find.text('Test')).evaluate().isNotEmpty;
      if (onPlaylist) break;
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    // Playlist de test tirée d'un fichier : pas d'« Actualiser » (rien à recharger), mais renommer et supprimer.
    expect(find.text('Renommer'), findsOneWidget);
    expect(find.text('Supprimer'), findsOneWidget);
  });
}
