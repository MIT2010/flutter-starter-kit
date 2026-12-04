// Every hand-written Dart file stays at or under 500 lines of code.
//
// Comment lines (`//`, `///`, and lines inside `/* */`) and blank lines do
// not count, so documenting a file never pushes it over. Generated files
// are exempt. When a file is about to cross the limit, split it first:
// widgets that don't use the page's state move to `widgets/`; a large test
// file splits per group, with shared mocks/fixtures in a `*_harness.dart`.

import 'package:flutter_test/flutter_test.dart';

import 'source_files.dart';

const maxCodeLines = 500;

int codeLines(List<String> lines) {
  var count = 0;
  var inBlock = false;
  for (final raw in lines) {
    final line = raw.trim();
    if (inBlock) {
      if (line.contains('*/')) inBlock = false;
      continue;
    }
    if (line.isEmpty || line.startsWith('//')) continue;
    if (line.startsWith('/*')) {
      inBlock = !line.contains('*/');
      continue;
    }
    count++;
  }
  return count;
}

void main() {
  test('codeLines ignores comments and blank lines', () {
    expect(codeLines(['// a', '', '/* b', 'c */', '/// d', 'final x = 1;']), 1);
  });

  for (final root in ['lib', 'test']) {
    test('no file under $root/ exceeds $maxCodeLines code lines', () {
      final tooLong = [
        for (final file in handWrittenDartFiles(root))
          if (codeLines(file.lines) > maxCodeLines)
            '${file.path} (${codeLines(file.lines)})',
      ];
      expect(tooLong, isEmpty, reason: 'Split these files; see the header.');
    });
  }
}
