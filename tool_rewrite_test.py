import io

p = 'test/features/customer_home/home_navigation_spay_redesign_test.dart'
s = io.open(p, encoding='utf-8').read()

s = s.replace(
  "import 'package:servio_mobile/features/customer_home/widgets/big_category_grid.dart';",
  "import 'package:servio_mobile/features/customer_home/widgets/home_domain_chips.dart';",
)
assert 'home_domain_chips.dart' in s

s = s.replace(
  'expect(find.byType(BigCategoryGrid), findsOneWidget);',
  'expect(find.byType(HomeDomainChips), findsOneWidget);',
)
assert 'find.byType(HomeDomainChips), findsOneWidget' in s

lines = s.split('\n')
start = None
for i, l in enumerate(lines):
  if 'BigCategoryGrid resolves 8 distinct domain box colors' in l:
  start = i - 1
  break
assert start is not None and lines[start].strip().startswith('for (final isDark')

end = None
for j in range(start, len(lines)):
  if lines[j].rstrip() == '  }' and j + 1 < len(lines) and lines[j + 1].rstrip() == '  });':
  end = j + 1
  break
assert end is not None, 'end not found'

new_block = """  for (final isDark in [false, true]) {
  testWidgets(
  'HomeDomainChips resolves distinct domain icon colors (${isDark ? 'Dark' : 'Light'})',
  (tester) async {
  await tester.pumpWidget(
  MaterialApp(
  theme: isDark ? AppTheme.dark() : AppTheme.light(),
  home: Scaffold(
  body: HomeDomainChips(
  onDomainTap: (_) {},
  onProductsTap: () {},
  onAllCategoriesTap: () {},
  ),
  ),
  ),
  );
  await tester.pumpAndSettle();

  final resolvedColors =
  isDark ? ServioColorTokens.dark : ServioColorTokens.light;
  const expectedKeys = <String>[
  'repair',
  'home',
  'cleaning',
  'maintenance',
  'environment',
  'automotive',
  ];
  final seenForegrounds = <int>{};
  for (final key in expectedKeys) {
  final expected = ServioDomainPalette.resolve(resolvedColors, key);
  final icon = tester.widget<Icon>(
  find
  .descendant(
  of: find.byType(HomeDomainChips),
  matching: find.byWidgetPredicate(
  (widget) =>
  widget is Icon && widget.color == expected.foreground,
  ),
  )
  .first,
  );
  expect(icon.color, expected.foreground);
  seenForegrounds.add(expected.foreground.toARGB32());
  }
  expect(seenForegrounds.length, expectedKeys.length);
  },
  );
  }
  });"""

lines[start:end + 1] = new_block.split('\n')
io.open(p, 'w', encoding='utf-8', newline='').write('\n'.join(lines))
print('ok')
