import 'package:flutter_test/flutter_test.dart';
import 'package:quan_ly_kho/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    expect(const QuanLyKhoApp(), isNotNull);
  });
}
